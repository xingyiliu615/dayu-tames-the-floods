import 'dart:async';

import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';

/// 设备运行状态事件流。
///
/// 原生 `WaterControlState` 是进程内唯一接水会话；页面只订阅状态并刷新数据，
/// 消费提示仍由原生通知负责（docs/UI_SPEC.md 首页）。
abstract class DeviceStateRepository {
  Stream<DeviceControlState> watch();
}

/// 通过 Pigeon 事件通道订阅原生 `WaterControlState`。
class PigeonDeviceStateRepository implements DeviceStateRepository {
  @override
  Stream<DeviceControlState> watch() => watchDeviceState();
}

/// 内存假事件流：debug 与测试用，按需 [emit]。
class FakeDeviceStateRepository implements DeviceStateRepository {
  final StreamController<DeviceControlState> _controller =
      StreamController<DeviceControlState>.broadcast();
  DeviceControlState? _current;

  DeviceControlState? get current => _current;

  void emit(DeviceControlState state) {
    _current = state;
    if (!_controller.isClosed) _controller.add(state);
  }

  @override
  Stream<DeviceControlState> watch() async* {
    final current = _current;
    if (current != null) yield current;
    yield* _controller.stream;
  }

  Future<void> dispose() => _controller.close();
}
