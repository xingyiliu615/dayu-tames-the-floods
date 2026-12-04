# 贡献指南

感谢你愿意改进大禹治水。提交 Issue 或 Pull Request 前，请先阅读本文件与 [README](README.md)。

## 可以贡献什么

- 可复现的 Bug、界面/无障碍问题、文档错误；
- 不改变业务语义的 Flutter UI、主题、文案与测试改进；
- 构建、CI、发布脚本与文档改进。

涉及 Kotlin CORE 业务逻辑、网络协议、签名、账号存储或新权限的改动，请先开 Issue 讨论；不要直接提交大段重写。

## 不要提交

- `secrets.properties`、真实 API 地址、签名盐值、token、cookie、完整手机号、设备完整编号；
- keystore、`.jks`、`.p12`、base64 密钥或任何密码；
- 真实账号/支付截图、未脱敏日志；
- 从第三方项目复制但未登记来源与许可证的代码。

## 开发与验证

```bash
cd flutter_app
flutter pub get
flutter analyze
flutter test

cd android && ./gradlew testDebugUnitTest && cd ..

cd ../..
bash flutter_app/tool/check_core_unchanged.sh
bash flutter_app/tool/check_core_vs_tag.sh
bash flutter_app/tool/check_rename.sh
bash flutter_app/tool/check_forbidden_terms.sh
python flutter_app/tool/check_icon_padding.py
```

- 只新增对改动直接相关的测试；不要为了通过而删除/跳过已有测试。
- 修改 CORE 文件前必须获得维护者确认，并按 `docs/core-change-allowlist.md` 登记。
- 修改图标源后运行 `docs/logo/tools/export_logo.py` 与 `build_preview.py`，再跑图标留白检查。
- 修改 Pigeon 契约后运行 `flutter_app/tool/gen_pigeon.sh`，并确认生成文件无意外漂移。

## Pull Request

- 一个 PR 只做一件事；说明动机、行为变化、验证命令与结果。
- 不 force-push 已公开分支，不改写共享历史。
- UI 改动请附截图/录屏（脱敏）；无障碍相关请说明 TalkBack 与 200% 字体结果。
- 提交信息用「范围: 说明」，例如 `fix(update): 校验失败时删除缓存`。

## 许可证

提交即表示你同意以本项目的 GPL-3.0 许可证发布你的贡献；来自其他项目的代码必须兼容 GPL-3.0 并保留来源与许可证声明。
