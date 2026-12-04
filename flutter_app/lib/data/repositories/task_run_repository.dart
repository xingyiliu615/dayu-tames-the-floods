import 'dart:async';

import 'package:dayu_zhishui/data/fake/fake_data.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';

/// 任务运行进度与结果事件流（Kotlin 前台服务是唯一执行者）。
///
/// 事件只携带脱敏账号标签、核心日志、通道状态与已核验积分；
/// Dart 只订阅并展示，不参与任务调度或积分计算。
abstract class TaskRunRepository {
  Stream<TaskRunSnapshot> watch();
}

/// 通过 Pigeon 事件通道订阅核心 `TaskRunRepository.state`。
class PigeonTaskRunRepository implements TaskRunRepository {
  @override
  Stream<TaskRunSnapshot> watch() => watchTaskRun();
}

/// 内存假事件流：debug 与测试用，按需 [emit]。
class FakeTaskRunRepository implements TaskRunRepository {
  final StreamController<TaskRunSnapshot> _controller =
      StreamController<TaskRunSnapshot>.broadcast();
  TaskRunSnapshot? _current;
  Timer? _timer;

  TaskRunSnapshot? get current => _current;

  void emit(TaskRunSnapshot snapshot) {
    _current = snapshot;
    if (!_controller.isClosed) _controller.add(snapshot);
  }

  /// debug 手动验证：运行中 → 频控等待 → 部分失败结束（约 1.8 秒）。
  ///
  /// 只用于 `USE_FAKE_DATA=true` 的手动验收，不进入正式构建。
  void simulateRun() {
    _timer?.cancel();
    emit(fakeTaskRunRunning());
    _timer = Timer(const Duration(milliseconds: 900), () {
      emit(fakeTaskRunRateLimited());
      _timer = Timer(const Duration(milliseconds: 900), () {
        emit(fakeTaskRunPartial());
      });
    });
  }

  @override
  Stream<TaskRunSnapshot> watch() async* {
    final current = _current;
    if (current != null) yield current;
    yield* _controller.stream;
  }

  Future<void> dispose() {
    _timer?.cancel();
    _timer = null;
    return _controller.close();
  }
}
