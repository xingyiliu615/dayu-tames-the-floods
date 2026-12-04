import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dayu_zhishui/app/app.dart';
import 'package:dayu_zhishui/features/legal/third_party_licenses.dart';
import 'package:dayu_zhishui/theme/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // F8：在首帧前登记上游项目、FlClash 派生代码与原生依赖的许可证条目。
  registerThirdPartyLicenses();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  // 启动时读取本机设置：主题与使用须知同意记录都来自 shared_preferences。
  // 只读本机文件，不发起任何网络请求；首帧随即进入同意门禁。
  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const WaterWidgetApp(),
    ),
  );
}
