# Release 混淆规则（与原工程 app/proguard-rules.pro 的 ML Kit 规则保持一致）。
#
# 反射/序列化审查（会话 9）：
# - Pigeon 生成的 Dart/Kotlin 代码全部是直接方法调用与 StandardMessageCodec 编解码，
#   不使用反射、注解处理器或 Kotlin Serialization，R8 可安全裁剪/重命名。
# - CORE（网络/账号/任务/服务/小部件/磁贴/通知）不使用反射；manifest 注册的
#   Activity/Service/Receiver/Tile 由 AGP 自动生成 keep 规则。
# - 支付宝 SDK 自带 consumer ProGuard 规则；org.json 为直接调用。
# - Quickie（bundled）基于 CameraX + ML Kit，ML Kit 内部按类名反射加载模型，
#   必须保留下列规则，否则 release 包扫码会在运行时崩溃。
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_** { *; }
