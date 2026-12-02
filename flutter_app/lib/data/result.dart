import 'package:flutter/services.dart' show PlatformException;

import 'app_error.dart';

/// 统一的异步结果：`Ok` 携带值，`Err` 携带业务错误。
sealed class Result<T> {
  const Result();

  bool get isOk => this is Ok<T>;

  bool get isErr => this is Err<T>;

  T? get valueOrNull => switch (this) {
        Ok(:final value) => value,
        Err() => null,
      };

  AppError? get errorOrNull => switch (this) {
        Err(:final error) => error,
        Ok() => null,
      };
}

class Ok<T> extends Result<T> {
  const Ok(this.value);

  final T value;
}

class Err<T> extends Result<T> {
  const Err(this.error);

  final AppError error;
}

/// 执行 [action] 并包装为 [Result]。
///
/// `PlatformException` 会映射为业务错误，其它异常落到 `unknown`；
/// 不吞掉取消类异常（当前 Dart SDK 无 `CancellationException` 类型，按类型名防御性识别）。
Future<Result<T>> guard<T>(Future<T> Function() action) async {
  try {
    return Ok<T>(await action());
  } on PlatformException catch (e) {
    return Err<T>(AppError.fromPlatformException(e));
  } catch (e) {
    if (_isCancellation(e)) {
      rethrow;
    }
    return Err<T>(const AppError(AppErrorCode.unknown, '未知错误', 'UNKNOWN'));
  }
}

/// `void` 方法的 guard 版本，返回 `Result<void>`。
Future<Result<void>> guardUnit(Future<void> Function() action) async {
  try {
    await action();
    return const Ok<void>(null);
  } on PlatformException catch (e) {
    return Err<void>(AppError.fromPlatformException(e));
  } catch (e) {
    if (_isCancellation(e)) {
      rethrow;
    }
    return const Err<void>(
      AppError(AppErrorCode.unknown, '未知错误', 'UNKNOWN'),
    );
  }
}

bool _isCancellation(Object e) =>
    e.runtimeType.toString() == 'CancellationException';
