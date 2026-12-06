# 大禹治水（Flutter 混合改造）：项目总规则（每次会话必读）

## 1. 背景
上游 life-798（原包名 com.water.widget，MIT）是"慧生活798"的非官方 Android 客户端：Kotlin + Jetpack Compose + miuix，Gradle Kotlin DSL，源码通过 sourceSets 指向仓库根目录 src/main 与 src/test（以实际目录为准）。
现改造为"Flutter 界面 + 原生 Kotlin 核心"：
- Dart 只负责应用内全部页面。
- 网络、签名、账号、任务、存储、桌面小部件、快捷设置磁贴、前台服务、通知全部留在 Kotlin，逻辑不变。
- 界面遵循 Material 3 规范：Material You、动态取色、连续圆角、多档吸附底部弹窗。

## 2. 目录与分支
- 分支 feature/flutter-hybrid；起点 tag pre-flutter；每个会话结束打 tag sN-done（如 s1-done）。
- 原有 Compose 工程（src/main、src/test、app/ 等）保持原位，仅作参考与回退，会话 9 之前禁止修改。
- 新工程在 flutter_app/：Flutter 宿主；android/app 内含从原仓库"复制"的 CORE 文件，加上新增的 com.dayu.zhishui.bridge 适配包。
- 文档在 docs/：core-vs-ui.md、bridge-inventory.md、feature-checklist.md、bridge-coverage.md、design-spec.md、UI_SPEC.md、PROGRESS.md、agent-lessons.md。

## 3. 绝对禁止
1. 修改 CORE 文件的逻辑。CORE 清单见 docs/core-vs-ui.md。只允许在 bridge 包内新增文件。若必须改 CORE（例如为暴露方法而改可见性），先停下问我。
2. 让 token、cookie、签名盐值、API 地址、完整手机号出现在 Dart 代码、日志、提交、截图或文档里。通道 DTO 只能带脱敏手机号和不透明的 accountId。
3. 修改 applicationId（现为 com.dayu.zhishui）、签名配置、已有的存储文件名/SharedPreferences 键名，保证覆盖安装后旧数据仍在。改名/品牌迁移由会话提示词明确授权时除外（见阶段二 I）。
4. 凭记忆或猜测调用核心类的方法。调用前必须打开源码确认签名、线程、异常。
5. 未运行验证命令就声称"完成"。
6. 悄悄引入新依赖、新权限、新导出组件。新增的必须写进 PROGRESS.md 并说明理由。
7. 提交 secrets.properties、keystore、真实账号数据。

## 4. 工作流程（每个会话）
1. 阅读 AGENTS.md、docs/PROGRESS.md、docs/agent-lessons.md，以及本次相关文档。
2. 确认在 feature/flutter-hybrid 分支，工作区干净。
3. 输出不超过 15 行的计划，然后直接执行。
4. 执行后运行第 6 节验证命令，失败则修复，直到通过。
5. 更新 docs/PROGRESS.md，git commit（信息说明做了什么），打 tag。
6. 按第 9 节格式输出收尾报告。

## 5. 必须停下并询问我的情形
- 需要修改 CORE 文件。
- 业务逻辑写在 UI 层（Activity/Composable）里，无法原样搬运。
- 需要升降级 Gradle/AGP/Kotlin/Flutter，超出模板默认范围。
- 需要新增权限、导出组件或新的网络域名。
- 对某个 API 的行为不确定。
- 同一个验证失败修了 2 次仍不过。
- **未经我明确要求，不得新增功能、页面、入口、文案、视觉元素或“优化项”。不确定是否需要加入的内容，先通过 harness 弹窗让我审批；我明确点名的改动才直接做。**（2026-12-06 用户要求）

## 6. 验证命令（以实际为准，并写入 PROGRESS.md）
- 原工程基线：./gradlew testDebugUnitTest assembleDebug
- Flutter：cd flutter_app && flutter pub get && flutter analyze && flutter test && flutter build apk --debug --target-platform android-arm64
- 图标留白：python flutter_app/tool/check_icon_padding.py（渲染前景/单色层像素，断言 ≤52×52dp、居中、启动页 ≤70%）
- 禁用词：bash flutter_app/tool/check_forbidden_terms.sh（GPL-3.0 必要声明豁免见 docs/forbidden-terms-allowed.txt）
- 核心一致性：bash flutter_app/tool/check_core_unchanged.sh（会话 1 创建）
- 密钥检查：git check-ignore -v secrets.properties 有输出，且 git log --all -- secrets.properties 为空

## 7. 代码规范
Dart 目录：
- lib/app：路由与外壳
- lib/theme
- lib/widgets：通用组件
- lib/features/<home|tasks|me|device|wallet|...>
- lib/data：Pigeon 封装、repository、fake

规则：
- 状态管理使用 Riverpod（会话 3 确认）。
- 单文件不超过约 300 行，Widget 内不写业务逻辑。
- 所有异步状态统一为 loading / empty / error(可重试) / data。
- 禁止硬编码颜色、字号、间距、圆角、字符串：样式来自 theme/tokens，文案集中在 lib/l10n 或 strings.dart（中文）。
- Kotlin bridge 只做适配（调用既有类并映射 DTO），不复制业务判断。必须从 UI 层抽出的逻辑，逐字搬运并注释来源（// moved from XxxActivity.kt:行号）。

## 8. 页面会话完成定义（DoD）
- 只使用 lib/widgets 的通用组件，页面内无手写样式。
- 四种状态齐全：加载（骨架）、空、错误（可重试）、数据。
- 破坏性操作有二次确认。
- 触控目标不小于 48dp；文字对比度不低于 4.5:1；状态不只靠颜色；字体放大到 200% 不截断；语义标签（Semantics）完整。
- 浅色、深色、纯黑、动态取色开关均正常。
- 窄屏、宽屏（平板/折叠）均不破版。
- 有该页面 view-model 的单元测试（用 fake 数据源）；关键组件有 widget test。
- flutter analyze 零 error，零新增 warning。

## 9. 收尾报告格式
- 完成：
- 未完成：
- 决定与理由：
- 风险与已知问题：
- 你需要手动验证的清单（真机，逐条写步骤与预期）：
- 下一会话需知：

## 阶段二规则（与前文冲突时以本节为准）

### A. 项目参数表（我填写。任何 <待填> 未填时，涉及它的会话必须停下问我，禁止猜测）
- 应用显示名：大禹治水
- 新 applicationId：com.dayu.zhishui（namespace、Kotlin/Java 包名、Dart 包名 dayu_zhishui 已同步，R1）
- versionName：1.0.0；versionCode 起始值：1（R1，pubspec 1.0.0+1）
- GitHub 仓库：xingyiliu615/dayu-tames-the-floods（2026-12-04 由我确认；F9 起为真实更新源）
- Gitee 仓库：liu-xingyi-starrr/dayu-tames-the-floods（2026-12-04 由我确认）
- 权利方联系邮箱：仅 GitHub Issues（不公开个人邮箱）
- 版权行：不新增个人版权行（2026-12-04 确认，沿用 D114）
- 许可证选项：GPL-3.0（会话 3 起；上游 life-798 为 MIT，NOTICE 保留上游 MIT 文本）
- 上游：nocookies111/life-798（MIT），基线 commit 86566185aac1138e80c49ff0267d42a18f3452ec

### B. 对 CORE 的修改
默认仍禁止修改 CORE。只有会话提示词点名的文件、且改动属于该会话目的时才可改。每次修改必须：
1. 先写或确认有单元测试覆盖；
2. 在 docs/core-change-allowlist.md 追加：文件、行范围、原因、日期、会话；
3. check_core_unchanged.sh 只对清单内文件放宽，其余仍严格；
4. 改动最小，不顺手重构。

### C. 秘密与日志
不得在代码、日志、文档、提交、截图、会话输出中出现 token、cookie、签名盐值、API 地址、完整手机号、keystore 及其密码。需要真实值的步骤，由我自己在本机完成，你只给命令和说明。

### D. 第三方代码复用
复制或改写任何外部项目（含 GPL 项目、PiliPlus、InstallerX-Revived、pub 包源码等）的代码前：
1. 先读其 LICENSE 原文，确认类型；
2. 许可证不明确或与本项目不兼容，则不复制，只参考视觉和交互；
3. 复制/改写后在文件头注明来源文件、commit hash、许可证，并登记到 docs/THIRD_PARTY_REUSE.md。

### E. 先查证再使用
使用新的 Android API、pub 包、厂商能力前，必须查官方文档或包源码确认，并把链接、版本、结论写入 PROGRESS.md 的决定记录。查不到就停下问我，不得凭记忆调用。

### F. 性能与省电预算
- 静止页面无持续动画、无定时器；动画仅在可见且有活动时运行。
- 单次页面转场 ≤ 300ms，微交互 ≤ 200ms。
- 尊重系统"移除动画"（MediaQuery.disableAnimations），退化为无动画或静态表现。
- 禁止 BackdropFilter/模糊与大量 saveLayer；常驻动画组件包 RepaintBoundary，TickerMode 关闭时停止。
- 应用进入后台时停止所有 UI 动画与轮询（前台服务中的任务除外）。
- 验证：flutter run --profile + DevTools 检查关键页面帧耗时与重建次数，结果写入 PROGRESS.md。

### G. 动画不得干扰操作
不阻塞输入；不自动弹出覆盖层；动画期间点击目标位置不变；形变前后控件尺寸稳定。

### H. 流程
- 新分支 feature/v2-polish（从 feature/flutter-hybrid 切出）；每个会话结束打 tag f0-done、f1-done……
- 每个会话结束必须通过：flutter analyze、flutter test、Kotlin 单测、flutter build apk --debug、check_core_unchanged.sh、密钥检查（git check-ignore -v secrets.properties 有输出，git log --all -- secrets.properties 为空）。
- 收尾报告沿用第 9 节格式。

### I. R1 改名授权（已执行：tag before-rename / r1-done）
- 可改 applicationId、namespace、Kotlin/Java 包名、Dart 包名；在 CORE 与 ANDROID-COMPONENT 文件中只做包名/品牌串的机械替换（package、import、全限定类名、Intent action、User-Agent），不改类名、方法名、变量名与逻辑。
- 排除目录：third_party/、m3_reference/、.git/；legacy/ 是上游基线，保留旧包名，并被 check_rename.sh 排除在扫描外。
- 检查：`bash flutter_app/tool/check_rename.sh`（禁用串见脚本头；豁免逐项写在 docs/rename-allowed.txt）；`bash flutter_app/tool/check_core_unchanged.sh` 比较前把新包名归一化回旧包名。
- 本轮 CORE 改动只有包名/品牌串，登记见 docs/core-change-allowlist.md 的「R1」条目；更新检查在 F9 前于 Dart 层关闭（lib/app/feature_flags.dart）。