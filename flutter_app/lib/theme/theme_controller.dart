// Riverpod 主题控制器。FlClash 同样以 Riverpod 管理主题（`lib/manager/theme_manager.dart`）。
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:water_widget/theme/theme_settings.dart';

/// 在 `main()` 中通过 override 注入，避免 Widget 层重复异步读取。
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider 未注入'),
);

final themeControllerProvider =
    NotifierProvider<ThemeController, ThemeSettings>(ThemeController.new);

/// 主题控制器：唯一可写入口，持久化由 [ThemeStore] 完成。
class ThemeController extends Notifier<ThemeSettings> {
  late ThemeStore _store;

  @override
  ThemeSettings build() {
    _store = ThemeStore(ref.watch(sharedPreferencesProvider));
    return _store.read();
  }

  void setMode(AppThemeMode mode) => _update(state.copyWith(mode: mode));

  void setDynamicColor(bool enabled) =>
      _update(state.copyWith(dynamicColor: enabled));

  void setSeedColor(Color color) => _update(state.copyWith(seedColor: color));

  void reset() => _update(const ThemeSettings());

  void _update(ThemeSettings next) {
    if (next == state) return;
    state = next;
    unawaited(_store.write(next));
  }
}
