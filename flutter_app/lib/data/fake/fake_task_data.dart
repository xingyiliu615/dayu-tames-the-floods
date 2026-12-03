// 任务域的 fake 数据（会话 6）：账号统计、运行快照、结构化运行记录。
//
// 记录文本沿用核心 TaskLogFormatter 的展示文案；积分变化只作为「核心给出的已核验结果」展示，
// 不在 Dart 侧计算或推断。
import 'package:water_widget/data/generated/bridge_api.g.dart';

const String _maskedPhone = '138****8000';
const String _maskedPhone2 = '139****9000';

bool fakeRiskConfirmed() => true;

TaskStartResult fakeTaskStartResult() =>
    TaskStartResult(result: TaskStartResultEnum.started, message: '任务已启动');

TaskRunRecord fakeTaskRecord({
  String accountLabel = '',
  required String time,
  required String text,
  bool failure = false,
  bool verified = false,
  int gained = 0,
}) =>
    TaskRunRecord(
      accountLabel: accountLabel,
      time: time,
      text: text,
      failure: failure,
      verified: verified,
      gained: gained,
    );

TaskOverview fakeTaskOverview() => TaskOverview(
      totalAccounts: 2,
      runnableAccounts: 2,
      dualPlatformAccounts: 1,
      canRun: true,
      summary: '2 个账号可运行',
    );

TaskOverview fakeTaskOverviewEmpty() => TaskOverview(
      totalAccounts: 0,
      runnableAccounts: 0,
      dualPlatformAccounts: 0,
      canRun: false,
      summary: '请先添加账户',
    );

/// 上一次已完成的任务批次（默认数据态）。
TaskRunSnapshot fakeTaskRun() => TaskRunSnapshot(
      running: false,
      totalGained: 13,
      logs: const ['开始运行全部账号', '全部完成，已确认增加 13 分'],
      lanes: const <TaskLaneSnapshot>[],
      result: TaskRunResultEnum.completed,
      records: <TaskRunRecord>[
        fakeTaskRecord(time: '09:00:00', text: '开始运行全部账号'),
        fakeTaskRecord(
          accountLabel: _maskedPhone,
          time: '09:00:02',
          text: '开始处理',
        ),
        fakeTaskRecord(
          accountLabel: _maskedPhone,
          time: '09:00:31',
          text: '签到成功 +5分',
        ),
        fakeTaskRecord(
          accountLabel: _maskedPhone,
          time: '09:01:03',
          text: '本账号已确认增加 5 分',
          verified: true,
          gained: 5,
        ),
        fakeTaskRecord(
          accountLabel: _maskedPhone2,
          time: '09:01:05',
          text: '开始处理',
        ),
        fakeTaskRecord(
          accountLabel: _maskedPhone2,
          time: '09:01:40',
          text: '任务失败 code=-1 任务已结束',
          failure: true,
        ),
        fakeTaskRecord(
          accountLabel: _maskedPhone2,
          time: '09:02:10',
          text: '本账号已确认增加 8 分',
          verified: true,
          gained: 8,
        ),
        fakeTaskRecord(time: '09:02:12', text: '全部完成，已确认增加 13 分'),
      ],
    );

/// 空数据态：没有任何运行记录。
TaskRunSnapshot fakeTaskRunEmpty() => TaskRunSnapshot(
      running: false,
      totalGained: 0,
      logs: const [],
      lanes: const <TaskLaneSnapshot>[],
      result: TaskRunResultEnum.none,
      records: const <TaskRunRecord>[],
    );

/// 运行中：两条通道进度（用于 debug/测试的状态演示）。
TaskRunSnapshot fakeTaskRunRunning() => TaskRunSnapshot(
      running: true,
      totalGained: 0,
      logs: const ['开始运行全部账号', '正在处理：138****8000'],
      lanes: <TaskLaneSnapshot>[
        TaskLaneSnapshot(
          laneId: 1,
          laneCount: 2,
          accountIndex: 1,
          accountCount: 1,
          accountLabel: _maskedPhone,
          currentTask: '每日签到',
          phase: TaskLanePhaseEnum.signingIn,
          gained: 0,
        ),
        TaskLaneSnapshot(
          laneId: 2,
          laneCount: 2,
          accountIndex: 1,
          accountCount: 1,
          accountLabel: _maskedPhone2,
          currentTask: '正在加载任务',
          phase: TaskLanePhaseEnum.loading,
          gained: 0,
        ),
      ],
      result: TaskRunResultEnum.none,
      records: <TaskRunRecord>[
        fakeTaskRecord(time: '09:10:00', text: '开始运行全部账号'),
        fakeTaskRecord(
          accountLabel: _maskedPhone,
          time: '09:10:01',
          text: '开始处理',
        ),
        fakeTaskRecord(
          accountLabel: _maskedPhone,
          time: '09:10:20',
          text: '每日签到: 未签到，优先执行',
        ),
      ],
    );

/// 运行中且出现频控等待（TokenTaskRateLimiter / 官方 60 秒重试）。
TaskRunSnapshot fakeTaskRunRateLimited() {
  final base = fakeTaskRunRunning();
  return TaskRunSnapshot(
    running: true,
    totalGained: 0,
    logs: [...base.logs, '请求过于频繁，60秒后重试一次'],
    lanes: <TaskLaneSnapshot>[
      TaskLaneSnapshot(
        laneId: 1,
        laneCount: 2,
        accountIndex: 1,
        accountCount: 1,
        accountLabel: _maskedPhone,
        currentTask: '签到受限，等待重试',
        phase: TaskLanePhaseEnum.waiting,
        gained: 0,
      ),
      base.lanes[1],
    ],
    result: TaskRunResultEnum.none,
    records: <TaskRunRecord>[
      ...base.records,
      fakeTaskRecord(
        accountLabel: _maskedPhone,
        time: '09:10:25',
        text: '签到频率限制，60秒后重试一次',
      ),
    ],
  );
}

/// 部分失败：有账号完成、有账号失败，仍展示已核验的积分变化。
TaskRunSnapshot fakeTaskRunPartial() => TaskRunSnapshot(
      running: false,
      totalGained: 5,
      logs: const ['开始运行全部账号', '任务结束，部分未完成，已确认增加 5 分'],
      lanes: const <TaskLaneSnapshot>[],
      result: TaskRunResultEnum.partial,
      records: <TaskRunRecord>[
        fakeTaskRecord(time: '09:10:00', text: '开始运行全部账号'),
        fakeTaskRecord(
          accountLabel: _maskedPhone,
          time: '09:10:01',
          text: '开始处理',
        ),
        fakeTaskRecord(
          accountLabel: _maskedPhone,
          time: '09:11:00',
          text: '本账号已确认增加 5 分',
          verified: true,
          gained: 5,
        ),
        fakeTaskRecord(
          accountLabel: _maskedPhone2,
          time: '09:11:20',
          text: '到账核验失败，保留此前已确认的积分；请稍后刷新积分明细',
          failure: true,
        ),
        fakeTaskRecord(time: '09:12:00', text: '任务结束 · 部分未完成 · 本次获得 5 分'),
      ],
    );
