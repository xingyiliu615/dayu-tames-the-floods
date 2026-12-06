// 应用级任务活动：不依赖任务页是否存在，持续同步原生任务快照。
//
// 解决两个问题：
// 1) 只在任务页订阅时，用户停留在首页/我的页，任务结束后额度与统计不会自动刷新；
// 2) 事件流在后台/厂商 ROM 上偶发断档时，运行中的状态可能与通知栏不一致。
// 这里在 AppShell 启动时订阅，运行中每 5 秒用原生快照兜底（仅前台），
// 状态变化时通知首页/额度等页面重新拉取；Dart 不解析日志、不计算积分。
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';

import 'package:dayu_zhishui/data/account_revision.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/result.dart';

final taskActivityProvider =
    NotifierProvider<TaskActivityController, TaskActivityState>(
      TaskActivityController.new,
    );

@immutable
class TaskActivityState {
  const TaskActivityState({this.run});

  final TaskRunSnapshot? run;

  bool get running => run?.running ?? false;

  int get totalGained => run?.totalGained ?? 0;
}

class TaskActivityController extends Notifier<TaskActivityState> {
  StreamSubscription<TaskRunSnapshot>? _subscription;
  Timer? _poll;
  bool _started = false;
  bool _foreground = true;

  @override
  TaskActivityState build() {
    ref.onDispose(() {
      _subscription?.cancel();
      _subscription = null;
      _poll?.cancel();
      _poll = null;
    });
    return const TaskActivityState();
  }

  /// 在应用外壳启动时调用一次；之后由事件流和前台轮询共同维护。
  void ensureStarted() {
    if (_started) return;
    _started = true;
    _subscription = ref
        .read(taskRunRepositoryProvider)
        .watch()
        .listen(_onSnapshot, onError: (Object _) {});
    scheduleMicrotask(() => unawaited(refresh()));
  }

  /// 应用前后台切换时调用；后台停掉兜底轮询，前台恢复并立即对齐一次。
  void setForeground(bool value) {
    if (_foreground == value) return;
    _foreground = value;
    if (value) {
      unawaited(refresh());
    } else {
      _poll?.cancel();
      _poll = null;
    }
  }

  /// 主动拉取原生最新快照（事件流断档、回前台、任务页刷新时兜底）。
  Future<void> refresh() async {
    final result = await ref.read(taskRepositoryProvider).currentTaskRun();
    if (!ref.mounted) return;
    if (result case Ok(:final value)) {
      _onSnapshot(value);
    }
  }

  void _onSnapshot(TaskRunSnapshot snapshot) {
    if (!ref.mounted) return;
    final wasRunning = state.running;
    state = TaskActivityState(run: snapshot);
    if (wasRunning && !snapshot.running) {
      // 任务结束可能改变积分/额度/统计；通知所有数据页重新拉取。
      ref.read(accountRevisionProvider.notifier).bump();
    }
    _syncPolling();
  }

  void _syncPolling() {
    if (_foreground && state.running) {
      _poll ??= Timer.periodic(const Duration(seconds: 5), (_) {
        unawaited(refresh());
      });
    } else {
      _poll?.cancel();
      _poll = null;
    }
  }
}
