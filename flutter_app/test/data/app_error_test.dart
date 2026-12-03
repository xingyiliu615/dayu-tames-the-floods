import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';

import 'package:water_widget/data/app_error.dart';

void main() {
  group('AppError.fromPlatformException', () {
    const cases = <String, AppErrorCode>{
      'NETWORK': AppErrorCode.network,
      'AUTH_EXPIRED': AppErrorCode.authExpired,
      'RISK_CONSENT_REQUIRED': AppErrorCode.riskConsentRequired,
      'RATE_LIMITED': AppErrorCode.rateLimited,
      'INVALID_INPUT': AppErrorCode.invalidInput,
      'UNKNOWN': AppErrorCode.unknown,
      'SOME_RANDOM': AppErrorCode.unknown,
    };

    cases.forEach((code, expected) {
      test('code "$code" -> $expected', () {
        final error = AppError.fromPlatformException(
          PlatformException(code: code),
        );
        expect(error.code, expected);
      });
    });

    test('message 使用 e.message', () {
      final error = AppError.fromPlatformException(
        PlatformException(code: 'NETWORK', message: '网络错误'),
      );
      expect(error.message, '网络错误');
    });

    test('message 为空时回退到「未知错误」', () {
      final error = AppError.fromPlatformException(
        PlatformException(code: 'NETWORK'),
      );
      expect(error.message, '未知错误');
    });

    test('rawCode 等于 e.code', () {
      final error = AppError.fromPlatformException(
        PlatformException(code: 'RATE_LIMITED', message: '太频繁'),
      );
      expect(error.rawCode, 'RATE_LIMITED');
    });
  });
}
