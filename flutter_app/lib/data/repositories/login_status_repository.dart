import 'dart:async';

import 'package:water_widget/data/generated/bridge_api.g.dart';

/// 账号登录状态事件流（用水 / 积分），用于账号页在原生检查后自动刷新。
///
/// 只推送不透明 accountId 与状态枚举，不含手机号或 token。
abstract class LoginStatusRepository {
  Stream<List<AccountLoginStatus>> watch();
}

/// 通过 Pigeon 事件通道订阅原生 `LoginStatusStore.changes`。
class PigeonLoginStatusRepository implements LoginStatusRepository {
  @override
  Stream<List<AccountLoginStatus>> watch() =>
      watchLoginStatus().map((event) => event.cast<AccountLoginStatus>());
}

/// 内存假事件流：debug 与测试用，按需 [emit]。
class FakeLoginStatusRepository implements LoginStatusRepository {
  final StreamController<List<AccountLoginStatus>> _controller =
      StreamController<List<AccountLoginStatus>>.broadcast();
  List<AccountLoginStatus>? _current;

  List<AccountLoginStatus>? get current => _current;

  void emit(List<AccountLoginStatus> statuses) {
    _current = statuses;
    if (!_controller.isClosed) _controller.add(statuses);
  }

  @override
  Stream<List<AccountLoginStatus>> watch() async* {
    final current = _current;
    if (current != null) yield current;
    yield* _controller.stream;
  }

  Future<void> dispose() => _controller.close();
}
