import 'package:flutter/services.dart' show PlatformException;

/// 应用层业务错误码，与通道层的稳定 code 一一对应。
enum AppErrorCode {
  network,
  authExpired,
  riskConsentRequired,
  rateLimited,
  invalidInput,
  unknown,
}

/// 统一的业务错误类型。
class AppError {
  const AppError(this.code, this.message, this.rawCode);

  final AppErrorCode code;
  final String message;
  final String rawCode;

  /// 把通道抛出的 [PlatformException] 映射为业务错误。
  factory AppError.fromPlatformException(PlatformException e) {
    return AppError(_mapCode(e.code), e.message ?? '未知错误', e.code);
  }

  static AppErrorCode _mapCode(String code) {
    switch (code) {
      case 'NETWORK':
        return AppErrorCode.network;
      case 'AUTH_EXPIRED':
        return AppErrorCode.authExpired;
      case 'RISK_CONSENT_REQUIRED':
        return AppErrorCode.riskConsentRequired;
      case 'RATE_LIMITED':
        return AppErrorCode.rateLimited;
      case 'INVALID_INPUT':
        return AppErrorCode.invalidInput;
      default:
        return AppErrorCode.unknown;
    }
  }

  @override
  String toString() =>
      'AppError(code: $code, message: $message, rawCode: $rawCode)';
}
