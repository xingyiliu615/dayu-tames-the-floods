import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:water_widget/theme/theme_settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ThemeStore 默认值', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    expect(ThemeStore(prefs).read(), const ThemeSettings());
  });

  test('ThemeStore 写入后可读回', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = ThemeStore(prefs);
    const next = ThemeSettings(
      mode: AppThemeMode.black,
      dynamicColor: true,
      seedColor: Color(0xFF3F51B5),
    );

    await store.write(next);

    expect(store.read(), next);
    expect(prefs.getString(ThemeStoreKeys.mode), 'black');
    expect(prefs.getBool(ThemeStoreKeys.dynamicColor), isTrue);
  });

  test('未知 mode 回退跟随系统', () async {
    SharedPreferences.setMockInitialValues({
      ThemeStoreKeys.mode: 'unknown',
    });
    final prefs = await SharedPreferences.getInstance();
    expect(ThemeStore(prefs).read().mode, AppThemeMode.system);
  });

  test('AppThemeMode 映射 ThemeMode', () {
    expect(AppThemeMode.system.materialMode, ThemeMode.system);
    expect(AppThemeMode.light.materialMode, ThemeMode.light);
    expect(AppThemeMode.dark.materialMode, ThemeMode.dark);
    expect(AppThemeMode.black.materialMode, ThemeMode.dark);
    expect(AppThemeMode.black.isDark, isTrue);
  });
}
