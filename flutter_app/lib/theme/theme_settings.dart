// 主题设置模型与本地持久化。旧 Kotlin `appearance_settings` 保持不变（见 docs/design-spec.md）。
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:water_widget/theme/app_color_scheme.dart';

enum AppThemeMode {
  system,
  light,
  dark,
  black;

  ThemeMode get materialMode => switch (this) {
        AppThemeMode.system => ThemeMode.system,
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark || AppThemeMode.black => ThemeMode.dark,
      };

  bool get isDark => this == AppThemeMode.dark || this == AppThemeMode.black;

  String get storageValue => name;

  static AppThemeMode fromStorage(String? value) => values.firstWhere(
        (mode) => mode.storageValue == value,
        orElse: () => AppThemeMode.system,
      );
}

@immutable
class ThemeSettings {
  const ThemeSettings({
    this.mode = AppThemeMode.system,
    this.dynamicColor = false,
    this.seedColor = AppColors.seed,
  });

  final AppThemeMode mode;
  final bool dynamicColor;
  final Color seedColor;

  bool get pureBlack => mode == AppThemeMode.black;

  ThemeSettings copyWith({
    AppThemeMode? mode,
    bool? dynamicColor,
    Color? seedColor,
  }) {
    return ThemeSettings(
      mode: mode ?? this.mode,
      dynamicColor: dynamicColor ?? this.dynamicColor,
      seedColor: seedColor ?? this.seedColor,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ThemeSettings &&
      other.mode == mode &&
      other.dynamicColor == dynamicColor &&
      other.seedColor == seedColor;

  @override
  int get hashCode => Object.hash(mode, dynamicColor, seedColor);
}

/// shared_preferences 键；加前缀避免与旧 Kotlin `appearance_settings` 冲突。
abstract final class ThemeStoreKeys {
  static const String mode = 'flutter.theme.mode';
  static const String dynamicColor = 'flutter.theme.dynamic_color';
  static const String seedColor = 'flutter.theme.seed_color';
}

class ThemeStore {
  ThemeStore(this._prefs);

  final SharedPreferences _prefs;

  ThemeSettings read() {
    final rawSeed = _prefs.getInt(ThemeStoreKeys.seedColor);
    return ThemeSettings(
      mode: AppThemeMode.fromStorage(_prefs.getString(ThemeStoreKeys.mode)),
      dynamicColor: _prefs.getBool(ThemeStoreKeys.dynamicColor) ?? false,
      seedColor: rawSeed != null ? Color(rawSeed) : AppColors.seed,
    );
  }

  Future<void> write(ThemeSettings settings) async {
    await Future.wait([
      _prefs.setString(ThemeStoreKeys.mode, settings.mode.storageValue),
      _prefs.setBool(ThemeStoreKeys.dynamicColor, settings.dynamicColor),
      _prefs.setInt(ThemeStoreKeys.seedColor, settings.seedColor.toARGB32()),
    ]);
  }
}
