// AppExit 的正式实现：flutter/services 的 SystemNavigator.pop()。
//
// Android 上会结束当前 Flutter Activity（等同系统返回键退出），效果与用户主动退出应用一致。
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:water_widget/app/app_exit.dart';

final appExitProvider = Provider<AppExit>((ref) => const ChannelAppExit());

class ChannelAppExit implements AppExit {
  const ChannelAppExit();

  @override
  Future<void> exit() => SystemNavigator.pop();
}
