// 中文文案集中处（通用 + 外壳 + 首页 + debug）。页面禁止硬编码用户可见字符串。
// 「我的/设置」「登录」文案分别见 strings_me.dart / strings_login.dart。
abstract final class AppStrings {
  static const String appName = '出水小部件';

  static const String confirm = '确定';
  static const String cancel = '取消';
  static const String close = '关闭';
  static const String loading = '加载中';
  static const String retry = '重试';
  static const String undo = '撤销';
  static const String save = '保存';

  static const String sheetDragHint = '拖拽调整高度';
  static const String emptyTitle = '暂无内容';
  static const String emptyMessage = '这里还没有数据，稍后再来看看。';

  // ============================ 外壳与导航 ============================
  static const String navHome = '首页';
  static const String navTasks = '任务';
  static const String navMe = '我的';
  static const String openDebugTools = '调试入口（仅 debug）';
  static const String debugSection = '调试';

  // ============================ 原生入口（通知/磁贴/小部件） ============================
  /// 以「出水恢复」方式打开应用时的提示；逐字沿用 ConfigActivity.kt:136 的 Toast 文案。
  static const String waterRecoveryHint = '控制中心出水失败，请检查用水登录信息、设备与签约状态';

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
  static const String deviceUndoHint = '已撤销删除（仅恢复本地记录）';
  static const String deviceStart = '启动';
  static const String deviceStop = '停止';
  static const String deviceStarting = '启动中';
  static const String deviceStopping = '停止中';
  static const String deviceRunning = '接水中';
  static const String deviceStarted = '已开始接水';
  static const String deviceStopped = '已停止接水';
  static const String deviceSyncFailed = '设备列表同步失败，可能不是最新。';

  static const String continueWaterLogin = '尚未完成用水登录';
  static const String continueWaterLoginMessage =
      '请前往「我的」页，用同一手机号再次短信登录并选择「用水登录」，完成后即可控制设备。';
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

  // ============================ 占位页 ============================
  static const String placeholderComingSoon = '即将上线';
  static const String quotaDetailTitle = '额度详情';
  static const String quotaDetailMessage = '这里将展示钱包余额、积分与充值；页面在后续会话实现。';
  static const String consumptionTitle = '消费记录';
  static const String consumptionMessage = '这里将展示按账号翻页的接水消费记录；页面在后续会话实现。';
  static const String addDeviceTitle = '添加设备';
  static const String addDeviceMessage = '这里将提供扫码或手动输入设备号；页面在后续会话实现。';
  static const String routeNotFound = '页面不存在';
  static const String routeNotFoundMessage = '请返回上一页重试。';

  // ============================ debug 画廊 ============================
  static const String galleryTitle = '组件画廊';
  static const String gallerySubtitle = '浅色 / 深色 / 纯黑 × 字体 1.0 / 1.5 / 2.0';
  static const String galleryCards = '卡片与指标';
  static const String galleryLists = '列表项与开关';
  static const String galleryStatus = '状态与空态';
  static const String gallerySheets = '弹层';
  static const String galleryOpenSheet = '打开底部弹窗';
  static const String galleryOpenDialog = '打开对话框';
  static const String gallerySheetTitle = '多档吸附底部弹窗';
  static const String gallerySheetBody = '向上拖动可吸附到 90% 高度，向下拖动回到 56%。';
  static const String galleryDialogTitle = '确认操作';
  static const String galleryDialogMessage = '这是一个使用统一样式的确认对话框，用于破坏性操作前的二次确认。';
  static const String galleryCardLabel = '默认卡片';
  static const String gallerySelectedCardLabel = '已选中的卡片';
  static const String galleryAmount = '1,234.56';
  static const String galleryMetricToday = '今日消费';
  static const String galleryMetricMonth = '本月消费';
  static const String galleryMetricYear = '本年消费';
  static const String galleryUnitYuan = '元';
  static const String galleryDevice = '客厅饮水机';
  static const String galleryDeviceSubtitle = '设备号 7980 1234';
  static const String galleryAccount = '138****8000';
  static const String gallerySwitch = '动态取色';
  static const String gallerySwitchSubtitle = '跟随系统壁纸颜色（Android 12+）';
  static const String galleryStatusOnline = '在线';
  static const String galleryStatusRunning = '运行中';
  static const String galleryStatusWarning = '待同步';
  static const String galleryStatusError = '失败';
  static const String galleryStatusNeutral = '未登录';
  static const String galleryEmptyMessage = '还没有运行记录，运行一次任务后会显示在这里。';
  static const String galleryThemeLight = '浅色';
  static const String galleryThemeDark = '深色';
  static const String galleryThemeBlack = '纯黑';
  static const String galleryScale = '字体';
}
