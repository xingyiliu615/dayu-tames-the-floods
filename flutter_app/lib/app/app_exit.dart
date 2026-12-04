// 退出应用的最小通道。Android 使用 SystemNavigator.pop()（见 channel_app_exit.dart），
// 测试中注入记录型实现；抽成接口是为了让 widget 测试能断言「不同意并退出」确实请求了退出。
abstract interface class AppExit {
  /// 请求关闭应用。返回后调用方不再做任何事。
  Future<void> exit();
}
