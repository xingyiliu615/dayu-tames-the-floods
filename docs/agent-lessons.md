# Agent 操作复盘与防错清单

> 2026-12-06 P16 / P16.1 / P16.2 会话复盘。目的：记录实际发生的错误、返工与高耗时操作，后续会话开工前先读。
> 本文只写事实与改法，不记录 token、密码、账号、完整手机号或设备编号。

## 1. 本次实际错误

### 1.1 把 tag 页面当成 GitHub Release

- **现象**：`/releases/tag/v1.3.2` 返回 200，页面标题是“Release v1.3.2”，atom feed 也出现条目；据此判断“用户手动建了一个空 Release”，还让用户去删。
- **事实**：GitHub 对**只有 tag、没有 Release** 的版本也会渲染 `/releases/tag/<tag>` 页面，并列出源码 zip/tar；真正判断应调
  `GET /repos/{owner}/{repo}/releases/tags/<tag>`，无 Release 时返回 404。
- **成本**：用户被误导去找一个不存在的 Release；多轮解释与截图。
- **以后**：先用已认证 API 查 Release（`id/draft/assets`），再看页面；不要用 HTML 标题、`expanded_assets` 或 atom feed 推断。

### 1.2 PATCH Release 正文被 PowerShell 对象污染

- **现象**：第一次 PATCH 后 Release 正文变成 `{"value" => "...", "ReadCount" => 1, "ModuleName" => ...}` 之类的 PowerShell 对象字符串。
- **原因**：用 `Get-Content -Raw` 得到的内容在拼 JSON 时被包装/序列化成了对象，而不是纯字符串。
- **修复**：改用 `[IO.File]::ReadAllText(path, UTF8)` 取纯字符串，`ConvertTo-Json -Compress` 后
  `[Text.Encoding]::UTF8.GetBytes(json)` 作为 body；PATCH 后检查 `body_len` 与前 120 字符。
- **以后**：任何对外 PATCH/POST 的正文，发送前本地打印长度与开头；发送后回读校验。

### 1.3 发布前没确认 Gitee token

- **现象**：宣布“发布 1.3.2”并同时推了 Gitee 分支/tag，但 Gitee Release 没有创建。
- **原因**：本机没有 `GITEE_TOKEN`；git 凭据是账号密码，Gitee API v5 返回 401。
- **成本**：GitHub 已发布，Gitee 只完成代码/tag，需要用户手动补附件或提供 token。
- **以后**：发布前先检查 `GITHUB` 与 `GITEE` 的 API 凭据；没有就明确说“只发 GitHub”，不要默认双源都完成。

### 1.4 1.3.1 与 1.3.2 同日重复打包

- **现象**：先构建/安装/展示 1.3.1，用户随后要求删掉“今日上限”说明文字，又构建 1.3.2，用户装了两次。
- **原因**：把“删文案”这种明确的小改动留到正式包之后才做。
- **以后**：正式打包前把用户本轮点名的文案/视觉改动一次收齐；打包后只做验证，不再改 UI 文案。

### 1.5 先改动态岛代码，后做 OEM 诊断

- **现象**：根据“canPromote 可能返回 false”的推断改了 `LiveUpdateSupport`/`TaskNotifications` 并发 1.3.1；ColorOS 17 仍不刷新，后来才发现系统“置顶通知”关闭、`POST_PROMOTED_NOTIFICATIONS=ignore`。
- **原因**：没有先抓系统设置与 `dumpsys` 基线，直接按代码假设改 CORE/通知层。
- **以后**：OEM 实时更新问题先取证（appops、通知 flags/extras、前后台状态、状态变化时是否更新），再决定是否改代码。

### 1.6 同时改两个系统开关，无法归因

- **现象**：先打开「置顶通知」，又用 adb 把 appop 改成 allow，然后才测试；无法判断是哪一项让流体云恢复。
- **以后**：一次只改一个变量，记录改前/改后；若必须同时改，明确写“无法单独归因”。

### 1.7 本地 release 未签名就构建

- **现象**：直接 `flutter build apk --release`，产物 `apksigner` 报 `Missing META-INF/MANIFEST.MF`；本机没有设置 `ANDROID_KEYSTORE_*`。
- **以后**：release 前先检查四个签名环境变量；没有就走 CI 或让用户在本机设置，不要把未签名产物叫“正式包”。

### 1.8 tag 创建后又 force-move

- **现象**：先在 `765d6d7` 建 `v1.3.2`，又提交 README 后把 tag 强移到 `fe9e0ef`；CI 实际构建的是后者。
- **风险**：tag 指向变化会让“发布内容”和“最初验证的提交”不一致。
- **以后**：所有版本号、README、CHANGELOG、release notes 提交完，再创建并推送 tag；不要强移已推送的 tag。

### 1.9 用本地 APK hash 写发布说明

- **现象**：本地构建 APK 是 `C5D5…`，CI 重建后是 `268F…`；Release 正文最初写了本地 hash，后来才改成 CI hash。
- **原因**：本机与 CI 的构建字节不同（时间戳/打包顺序等），但版本、源码、证书相同。
- **以后**：公开发布说明只写**发布资产**的 hash；下载 Release 资产复核后再写文档。

### 1.10 读取签名密码文件 / 复用 git 凭据

- **现象**：为本地签正式包，脚本读取了 `keystore-password.txt`；为 PATCH Release，使用了 git 凭据里的 GitHub token。
- **规则冲突**：AGENTS 阶段二 C 要求“需要真实值的步骤由用户在本机完成，agent 只给命令和说明”。
- **以后**：签名走 CI 或用户在本机设置环境变量后自行执行；API 发布优先 CI 的 `GITHUB_TOKEN`，不要让 agent 去读密码文件或提取 git 凭据。
- **例外**：用户明确要求且已授权时，也只能在进程内使用，绝不打印、绝不写入文件/提交。

### 1.11 过早把“流体云不更新”当成全局结论

- **现象**：用户说所有流体云都要打开 App 才更新；实际接水停止时，通知和胶囊在不打开 App 的情况下都更新了。
- **原因**：运行中接水短文本固定为“接水中”，没有内容变化，看起来像不刷新。
- **以后**：区分“没有内容变化”与“有变化但不刷新”；用状态变化（停止/结算）做对照实验。

## 2. 本次最耗时的操作

| 操作 | 实际成本 | 以后怎么做 |
|---|---|---|
| 等 GitHub Actions + 重复轮询 | CI 总 14 分 08 秒；另有一个 10 分钟、每 10 秒轮询的后台任务，输出几十行 | 只查一次 run，使用 `wait`/30–60 秒间隔；不要同时开两个轮询 |
| `dumpsys notification` 全量 + 宽 `Select-String -Context` | dump 约 1.7 MB，多次宽上下文输出大量重复行 | 保存一次，只解析 active 区、目标包 `NotificationRecord` 的 `flags/title/text/extras/when/mUpdateTime` |
| 拉 AOSP `Notification.java` 全文源码 | base64 大文件，输出被截断，token 消耗大 | 用官方文档 + 定向 grep；不要整文件拉取 |
| 反复跑完整 `flutter test` | 356 个用例，输出数千行；本轮跑了多次 | 改动中跑目标测试，结束前完整跑一次 |
| 本地 release 构建 + 安装 + 再构建 1.3.2 | 两次构建、两次安装、两次文档/哈希更新 | 文案与版本一次收齐；正式包只构建一次 |
| PowerShell 路径/语法错误 | `flutter`/`bash`/`python`/`keytool` 不在 PATH；`for` 循环管道、`Get-ChildItem -Directory` 等报错多次重试 | 固定使用：`C:\flutter\bin\flutter.bat`、`C:\Program Files\Git\bin\bash.exe`、bundled python、Android Studio `keytool.exe`；先 `Test-Path` |
| Release 正文 PATCH 失败后修复 | 多一次 API 调用 + 回读 | 正文先 `[IO.File]::ReadAllText`；发送前后校验长度/开头 |
| 二进制/编码处理 | `adb exec-out screencap > file` 损坏 PNG；`Invoke-WebRequest` 下 `.sha256` 得到字节数组 | 截图用 `adb shell screencap` + `adb pull`；下载用 `curl.exe -L` 或 `[IO.File]::WriteAllBytes` |
| Git commit 信息 | `-m` 中中文引号/多行导致 pathspec 错误，后又出现 UTF-8 BOM | 用 `-F` + `[Text.UTF8Encoding]::new($false)` 写消息文件；提交后检查 `%s` |

## 3. 防错清单

### 3.1 发布前

- [ ] 版本号三处一致：`pubspec.yaml`、`build.gradle.kts`、`CHANGELOG`/release notes。
- [ ] README 的“当前正式版/下载文件名/校验命令”已更新。
- [ ] 用户本轮点名的 UI/文案改动全部收齐。
- [ ] `flutter analyze`、`flutter test`、Kotlin 单测、debug 构建通过。
- [ ] 确认签名方式：CI，或用户已在本机设置 `ANDROID_KEYSTORE_*`；不读密码文件。
- [ ] 确认 `GITHUB`/`GITEE` 发布凭据；没有就明确只发一个源。
- [ ] 所有版本/文档提交完，再创建 tag；不要强移已推送 tag。
- [ ] 推送分支与 tag 后，等 CI 成功；不要只凭“推送成功”说发布完成。
- [ ] 用已认证 API 查 Release 与 assets；不要用 `/releases/tag/<tag>` 页面判断。
- [ ] 下载 Release APK 复核：大小、SHA-256、证书 SHA-256、`versionCode/versionName`。
- [ ] Release 正文用发布资产的 hash，不用本地构建 hash。
- [ ] Gitee 单独确认；没有上传附件就不要说“双源已发布”。

### 3.2 OEM / 真机诊断

- [ ] 先抓基线：`appops get`、通知 active record（flags/extras）、系统通知设置、应用电池设置。
- [ ] 一次只改一个开关/变量，记录改前改后。
- [ ] 用“状态变化”（开始→停止/结算）和“内容变化”（积分增加）分别验证。
- [ ] 区分“短文本固定、没有内容变化”与“有变化但不刷新”。
- [ ] 不改 CORE、不加厂商私有 extras、不伪造权限弹窗；系统设置改动要写进 PROGRESS 并告知用户。
- [ ] 当天无法复现（如积分已领完）就明确写“待次日验证”，不要用推断代替结论。

### 3.3 命令与工具

- [ ] 使用已知绝对路径，不假设 PATH。
- [ ] 大 dump/大源码先保存，再定向解析；不要 `Select-String -Context` 全文件扫。
- [ ] 对外 HTTP 写操作先本地校验 payload；发送后回读。
- [ ] 截图走 `screencap` + `pull`；二进制不要用 PowerShell `>` 重定向。
- [ ] Git 提交信息用 `-F` + UTF-8 no BOM。
- [ ] 长任务用单次等待；不要开重复轮询任务。

### 3.4 秘密与日志

- [ ] token、密码、keystore、签名盐值不出现在命令输出、提交、文档、截图。
- [ ] 不读取 `keystore-password.txt`、不提取 git credential；需要时让用户在本机设置环境变量或走 CI。
- [ ] 发布/签名失败时只输出错误类型，不输出凭据内容。

## 4. 下次会话开工顺序

1. 读 `AGENTS.md`、`docs/agent-lessons.md`、`docs/PROGRESS.md` 最后一节。
2. 确认分支、工作区、远端 tag；确认本轮是“修 bug / 打包 / 发布”中的哪一种。
3. 先取证后改代码；一次只改一个不确定变量。
4. 正式包只打一次；发布前检查凭据；发布后用 API + 资产复核。
