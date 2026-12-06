// 任务页与风险提示的中文文案。页面禁止硬编码用户可见字符串。
//
// 风险提示、运行状态副标题与积分说明逐字沿用原 Compose 实现：
// - 风险提示：原 Compose 工程 ui/TaskRiskDialog.kt
// - 状态副标题/说明：原 Compose 工程 ui/TaskScreen.kt
abstract final class TasksStrings {
  static const String tasksTitle = '任务';
  static const String taskRunningTopBar = '任务运行中，打开任务页查看进度';
  static String taskRunningTopBarGained(int gained) =>
      '任务运行中，已确认 +$gained 积分，打开任务页查看进度';
  static const String statusTitle = '今日任务';
  static const String runnableAccountsLabel = '可运行账号';
  static const String runnableAccountsUnit = '个';

  /// 运行状态副标题（与原 TaskScreen 一致）。
  static const String runningSubtitle = '任务运行中';
  static const String completedSubtitle = '本次任务已完成';
  static const String partialSubtitle = '部分任务未完成或到账未确认';
  static const String cancelledSubtitle = '本次任务已停止';
  static const String failedSubtitle = '本次运行失败，请查看记录';

  // ============================ 主按钮 ============================
  static const String runAction = '运行今日任务';
  static const String runningAction = '任务执行中';
  static const String startingAction = '正在启动任务…';
  static const String noAccountsAction = '请先添加账户';
  static const String needLoginAction = '请先完成登录';
  static const String needPointsAction = '账号未开通积分';
  static const String runSemantics = '运行今日积分任务';

  // ============================ 今日积分 ============================
  static const String dailyPointsLabel = '今日积分';
  static String dailyPointsValue(int earned, int total) => '$earned/$total';
  static String dailyPointsSemantics(int earned, int total) =>
      '今日积分已领取 $earned 分，共 $total 分';
  static const String dailyPointsUnknown = '任务信息加载后显示今日积分进度';
  static const String dailyPointsEmpty = '暂无任务';
  static const String dailyComplete = '今日积分已领取完成';
  static const String dailyCompleteMessage = '今日可领取的积分已全部到账，无需重复运行。';
  static String dailyCompleteAccounts(int done, int total) =>
      '已完成 $done/$total 个账号';
  static const String dailyCompleteAction = '今日积分已领取完成';

  // ============================ 未开通积分 ============================
  static const String pointsBlockedAction = '开通积分';
  static const String pointsBlockedHint = '当前账号未开通积分，开通后可运行今日任务。';
  static const String alreadyCompleted = '今日积分已领取完成，无需重复运行';
  static const String addAccountFirst = '请先在「我的」页添加账号';

  // ============================ 积分说明 ============================
  static String gainedSummary(String total) => '已确认增加 $total 积分';
  static const String gainedNote = '按官方累计积分确认，包含运行期间从其他途径获得的积分。';
  static const String noGainYet = '暂未确认有积分增加';
  static String verifiedChip(String gained) => '已核验 +$gained 分';

  // ============================ 运行中 ============================
  static const String laneFallback = '正在处理账号';
  static const String rateLimitHint = '任务间隔 30 秒；受限后等 60 秒重试一次，仍受限则跳过。';
  static const String progressSemantics = '任务执行进度';

  // ============================ 运行记录 ============================
  static const String recordsSection = '运行记录';
  static String recordsCount(int count) => '最近 $count 条 · 按账号分组';
  static const String recordsHistoryHint = '记录跨天保留，时间带日期；今日积分只统计当天。';
  static String recordsFailuresCount(int count) => '$count 条失败记录';
  static const String recordsFilterFailures = '仅看失败';
  static const String recordsNoFailuresTitle = '没有失败记录';
  static const String recordsNoFailuresMessage = '本次运行记录中没有失败项。';
  static const String overallGroup = '整体运行';
  static String groupCount(int count) => '$count 条记录 · 最新在前';
  static const String recordsEmptyTitle = '还没有运行记录';
  static const String recordsEmptyMessage = '运行一次任务后，这里会按账号显示结果与已核验的积分变化。';
  static String expandRecords(int count) => '展开全部 $count 条记录';
  static const String collapseRecords = '收起记录';
  static const String recordsClear = '清空运行记录';
  static const String recordsClearAction = '清空';
  static const String recordsClearTitle = '清空运行记录？';
  static const String recordsClearMessage = '将删除本机保存的全部任务运行记录，不影响账号、积分与任务执行。';
  static const String recordsClearConfirm = '清空';
  static const String recordsCleared = '运行记录已清空';
  static const String recordsClearRunning = '任务运行中，结束后再清空运行记录';
  static const String recordsClearFailed = '清空失败：';
  static const String recordFailure = '失败';
  static const String recordVerified = '已核验积分变化';
  static const String recordSuccess = '已确认';
  static const String recordInfo = '信息';

  // ============================ 空 / 错误 ============================
  static const String emptyTitle = '还没有可运行账号';
  static const String emptyMessage = '用手机号短信登录并添加账号后，才能运行积分任务。';
  static const String loadFailedTitle = '任务信息加载失败';
  static const String loadFailedMessage = '请检查网络后重试。';
  static const String refreshFailed = '刷新失败，显示的是上一次的数据。';

  // ============================ 运行结果提示 ============================
  static const String runStarted = '任务已开始，可在通知栏查看进度';
  static const String riskRequired = '请先阅读并确认风险提示';
  static String rateLimited(String message) =>
      '$message\n这是官方接口的频率限制，核心会按固定间隔等待重试或跳过，不会提高请求频率。';
  static const String confirmFailed = '确认失败：';

  // ============================ 风险提示 ============================
  // 逐字沿用 TaskRiskDialog.kt（含标点），不得改写或弱化。
  static const String riskTitle = '积分任务风险提示';
  static const String riskIntro = '运行积分任务可能触发官方平台的限制或风控，请在使用前充分了解以下风险。';
  static const String riskItemPointsLoss =
      '1. 积分损失：账号积分可能被扣除、清零或冻结，已经获得的积分也可能无法继续使用。';
  static const String riskItemNoPoints =
      '2. 无法获取积分：任务可能失败、奖励不到账，或长期无法继续获取积分；提示成功不代表实际到账。';
  static const String riskItemAccount =
      '3. 账号风控：账号可能被限制登录、限制功能或冻结，具体处理以官方平台为准。';
  static const String riskItemLimits =
      '4. 执行上限：单轮最多 120 项、今日总分上限 240 分；实际以服务端任务限额为准，并受 30 秒间隔与 2 小时运行上限约束。提高上限只减少本地截断，不会绕过官方频率限制。';
  static const String riskOutro = '请谨慎使用重要账号，优先通过官方渠道完成任务；出现异常时立即停止任务，并联系官方核实。';
  static const String riskDisclaimerTitle = '免责声明';
  static const String riskDisclaimer =
      '本应用为非官方第三方工具，与官方平台无关联。任务是否成功、积分是否发放及账号处理结果均由官方平台决定。开发者不保证收益、积分到账或账号不受限制，也不承诺恢复积分或解除风控。请自行评估风险并自愿使用，因使用本功能产生的相关风险及损失由使用者自行承担；依法不得免除或限制的责任不受此提示影响。';
  static const String riskConfirm = '我已阅读并确认';
}
