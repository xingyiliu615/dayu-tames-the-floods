// 中文文案集中处（通用 + 外壳 + 首页）。页面禁止硬编码用户可见字符串。
// 「我的/设置」「登录」文案分别见 strings_me.dart / strings_login.dart。
abstract final class AppStrings {
  static const String appName = '大禹治水';

  static const String confirm = '确定';
  static const String cancel = '取消';
  static const String close = '关闭';
  static const String loading = '加载中';
  static const String retry = '重试';

  /// 不确定进度（波浪进度条）的语义值。
  static const String progressIndeterminate = '进行中';
  static const String undo = '撤销';
  static const String save = '保存';

  static const String sheetDragHint = '拖拽调整高度';
  static const String emptyTitle = '暂无内容';
  static const String emptyMessage = '这里还没有数据，稍后再来看看。';

  // ============================ 外壳与导航 ============================
  static const String navHome = '首页';
  static const String navTasks = '任务';
  static const String navMe = '我的';

  // ============================ 原生入口（通知/磁贴/小部件） ============================
  /// 以「出水恢复」方式打开应用时的提示。原 `ConfigActivity.kt:136` 的 Toast 文案为
  /// 「…请检查用水登录信息…」；F1 统一为单一登录后改为「登录信息」，行为与触发条件不变。
  static const String waterRecoveryHint = '控制中心出水失败，请检查登录信息、设备与签约状态';

  // ============================ 首页 ============================
  static const String homeTitle = '饮水控制中心';

  static const String quotaLabel = '可用额度';
  static const String quotaAccountLabel = '当前账号';
  static const String quotaAccountReadOnly = '只读账号，不可在此切换';
  static const String quotaOpenDetail = '查看额度详情';
  static const String quotaUnavailable = '登录后查看额度与消费统计';

  static const String statsSection = '消费统计';
  static const String statsToday = '今日';
  static const String statsMonth = '本月';
  static const String statsYear = '本年';
  static const String statsInfoTitle = '统计说明';
  static const String statsInfoEstimate = '水量按统一比例估算，不区分设备。';
  static const String statsInfoPending = '仅统计已获取的接水记录；部分账单可能尚未同步。';
  static const String statsInfoOpenRecords = '点击任意统计卡可查看消费记录。';
  static const String statsInfoSyncLabel = '同步状态：';

  static const String devicesSection = '设备';
  static const String addDevice = '添加设备';
  static const String addDeviceScan = '扫码添加';
  static const String addDeviceManual = '手动输入';
  static const String deviceIdPrefix = '设备号';
  static const String devicesEmptyTitle = '还没有设备';
  static const String devicesEmptyMessage = '点击「设备」右侧的加号，添加第一台设备。';
  static const String deviceDefault = '控制中心默认设备';
  static const String deviceMenu = '设备菜单';
  static const String deviceMenuSetDefault = '设为默认';
  static const String deviceMenuRename = '改别名';
  static const String deviceMenuDelete = '删除';
  static const String deviceSetDefault = '已设为控制中心默认设备';
  static const String deviceRenameTitle = '修改设备名称';
  static const String deviceRenameField = '显示名称';
  static const String deviceRenameHint = '留空则恢复默认名称';
  static const String deviceRenameSaved = '设备名称已保存';
  static const String deviceRenameReset = '已恢复默认名称';
  static const String deviceDeleteTitle = '删除设备？';
  static const String deviceDeleteMessage = '将从这台手机移除设备，并取消官方账号中的收藏。';
  static const String deviceDeleteWhileRunning = '请先停止接水，再删除设备';
  static const String deviceRemoved = '设备已移除';
  static const String deviceUndoHint = '已撤销删除（本地记录已恢复）';
  static const String deviceStart = '启动';
  static const String deviceStop = '停止';
  static const String deviceStarting = '启动中';
  static const String deviceStopping = '停止中';
  static const String deviceRunning = '接水中';
  static const String deviceStarted = '已开始接水';
  static const String deviceStopped = '已停止接水';
  static const String deviceSyncFailed = '设备列表同步失败，可能不是最新。';
  static const String deviceMonitoringEnded = '已结束本次接水监测';
  static const String deviceForceEnd = '结束监测';
  static const String deviceForceEndRetry = '结束并重试';
  static const String deviceForceEndTitle = '结束本次监测？';
  static const String deviceForceEndMessage =
      '只结束本机的接水监测，不会再次向设备发送停止指令。若设备仍在出水，请先在设备上停止；本次账单稍后可在消费记录中查看。';
  static const String deviceOtherAccountRunning = '另一个账号正在接水，请切换到该账号查看。';

  // ============================ 积分开通 ============================
  static const String pointsCardTitle = '积分功能尚未开通';
  static const String pointsCardMessage = '在官方客户端完成一次积分签到后，即可在本应用使用积分与任务。';
  static const String pointsCardAction = '去开通';
  static const String pointsPromptTitle = '开启积分功能';
  static const String pointsPromptMessage =
      '这个账号在服务端还没有积分档案。请到官方「慧生活798」App/小程序完成一次积分签到，'
      '然后回到本应用重新检测；如果仍不可用，请重新登录当前账号。';
  static const String pointsOpenOfficial = '去官方应用完成签到';
  static const String pointsActivate = '一键开启积分（自动签到）';
  static const String pointsActivateHint = '会使用当前账号完成一次官方签到，可能获得今日积分。';
  static const String pointsActivating = '正在开启积分…';
  static const String pointsActivateFailedTitle = '自动开启失败';
  static const String pointsRecheck = '我已签到，重新检测';
  static const String pointsLater = '稍后再说';
  static const String pointsStillDisabledTitle = '仍未检测到积分';
  static const String pointsStillDisabledMessage =
      '如果已经在官方客户端完成签到，请重新登录当前账号后再试。';
  static const String pointsRelogin = '重新登录当前账号';
  static const String pointsEnabledToast = '积分功能已开启';
  static const String pointsOpenOfficialFailed = '未找到官方应用或应用商店，请手动搜索「慧生活798」。';
  static const String pointsReloginHint = '完成签到后，请重新登录当前账号以刷新积分档案。';

  static const String continueWaterLogin = '尚未登录';
  static const String continueWaterLoginMessage =
      '请前往「我的」页，用同一手机号短信登录，完成后即可控制设备。';
  static const String goToMe = '去「我的」页';

  // ============================ 首页状态 ============================
  static const String loadFailedTitle = '数据加载失败';
  static const String loadFailedMessage = '请检查网络后重试。';
  static const String refreshFailed = '刷新失败，显示的是上一次的数据。';
  static const String notLoggedInTitle = '尚未登录';
  static const String notLoggedInMessage = '登录后即可查看额度与消费统计，并控制设备。';
  static const String loginExpiredTitle = '登录已失效';
  static const String loginExpiredMessage = '登录状态已失效，请前往「我的」页重新登录。';
  static const String loginExpiredRefresh = '重新登录后再下拉刷新即可恢复数据。';

  // ============================ 路由兜底 ============================
  static const String consumptionTitle = '消费记录';
  static const String routeNotFound = '页面不存在';
  static const String routeNotFoundMessage = '请返回上一页重试。';
}
