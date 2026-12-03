# water_widget（Flutter 宿主）

WaterWidget 的 Flutter 界面工程。完整的构建步骤、签名配置、CI 与许可证说明见仓库根目录 [README.md](../README.md)。

## 结构

- `lib/`：全部页面（`app` 外壳/路由、`features/*` 页面、`theme` 设计 token、`widgets` 通用组件、`data` Pigeon 封装与 repository）
- `pigeons/bridge_api.dart`：Dart ↔ Kotlin 的 Pigeon 契约（单一来源）
- `android/`：Flutter 宿主 + 从原工程复制的 Kotlin CORE + `com.water.widget.bridge` 适配包
- `tool/gen_pigeon.sh`：重新生成 Pigeon 代码（幂等）
- `tool/check_core_unchanged.sh`：校验 CORE 副本与 `legacy/src/main` 一致
- `tool/check_core_vs_tag.sh`：校验 CORE 相对 `pre-flutter` tag 无迁移引入的改动

## 常用命令

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --debug --target-platform android-arm64
flutter build apk --release --target-platform android-arm64   # 需签名环境变量
```
