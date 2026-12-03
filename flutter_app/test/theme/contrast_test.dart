import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/theme/app_theme.dart';

double _contrast(Color foreground, Color background) {
  final a = foreground.computeLuminance();
  final b = background.computeLuminance();
  final lighter = math.max(a, b);
  final darker = math.min(a, b);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  final schemes = <String, ColorScheme>{
    'light': AppTheme.light().colorScheme,
    'dark': AppTheme.dark().colorScheme,
    'pureBlack': AppTheme.dark(pureBlack: true).colorScheme,
  };

  for (final entry in schemes.entries) {
    final name = entry.key;
    final scheme = entry.value;

    test('$name: onSurface 在 surface / surfaceContainer 上 >= 4.5:1', () {
      for (final background in [scheme.surface, scheme.surfaceContainer]) {
        expect(
          _contrast(scheme.onSurface, background),
          greaterThanOrEqualTo(4.5),
          reason: 'onSurface on $background',
        );
      }
    });

    test('$name: onSurfaceVariant 在 surface / surfaceContainer 上 >= 4.5:1', () {
      for (final background in [scheme.surface, scheme.surfaceContainer]) {
        expect(
          _contrast(scheme.onSurfaceVariant, background),
          greaterThanOrEqualTo(4.5),
          reason: 'onSurfaceVariant on $background',
        );
      }
    });

    test('$name: primary 与 onPrimary >= 4.5:1', () {
      expect(
        _contrast(scheme.primary, scheme.onPrimary),
        greaterThanOrEqualTo(4.5),
      );
    });
  }

  test('纯黑方案 surface 为纯黑且 surfaceContainer 更深', () {
    final black = AppTheme.dark(pureBlack: true).colorScheme;
    expect(black.surface, Colors.black);
    expect(black.surfaceContainer, isNot(Colors.black));
    expect(black.surfaceContainer.computeLuminance(), lessThan(0.02));
  });
}
