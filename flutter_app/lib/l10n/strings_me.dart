// 「我的」页与设置二级页的中文文案。页面禁止硬编码用户可见字符串。
abstract final class MeStrings {
  static const String meTitle = '我的';
  static const String meLoadFailed = '账号信息加载失败';
  static const String meLoadFailedMessage = '请检查网络后重试。';
  static const String meRefreshFailed = '刷新失败，显示的是上一次的数据。';

  // ============================ 账号 ============================
  // F1：全应用只有一种登录（短信登录），不再出现「用水登录 / 积分登录」二分。
  static const String currentAccount = '当前账号';
  static const String currentAccountNoLogin = '未登录';
  static const String currentAccountNoLoginHint = '添加账号并登录后，即可接水、使用钱包与积分任务。';
  static const String accountSection = '账号管理';
  static const String accountSectionHint = '切换账号只在这里进行，首页不提供账号切换。';
  static const String accountAdd = '添加账号';
  static const String accountEmptyTitle = '还没有账号';
  static const String accountEmptyMessage = '用手机号短信登录，添加第一个账号。';
  static const String accountLoginStatus = '登录状态';
  static const String accountLoginValid = '有效';
  static const String accountLoginExpired = '已失效';
  static const String accountLoginNone = '未登录';
  static const String accountLoginUnchecked = '未检测';
  static const String accountLoginCheckFailed = '检测失败';
  static const String accountRelogin = '重新登录';
  static const String accountCheckStatus = '检查登录状态';
  static const String accountCheckingStatus = '正在检查登录状态…';
  static const String accountMenu = '账号菜单';
  static const String accountCopyToken = '复制登录信息';
  static const String accountCopyTitle = '复制敏感登录信息？';
  static const String accountCopyConfirm = '复制';
  static const String accountCopyMessage = '将通过系统剪贴板复制登录凭据，请勿发送给他人或粘贴到不可信应用。';
  static const String accountCopied = '已复制敏感凭据';
  static const String accountDelete = '删除账号';
  static const String accountDeleteTitle = '删除账号？';
  static const String accountDeleteMessage = '将从此手机移除该账号的登录信息与设备记录，不影响官方账号。';
  static const String accountDeleted = '账号已删除';
  static const String accountSwitched = '已切换当前账号';
  static const String accountSwitchFailed = '切换账号失败：';
  static const String accountDeleteFailed = '删除账号失败：';
  static const String accountCheckFailed = '检查登录状态失败：';
  static const String accountCopyFailed = '复制失败：';
  static const String accountBusy = '正在切换，请稍候…';
  static const String accountLegacyPointsToken = '存在历史积分凭据';
  static const String accountLegacyPointsTokenHint =
      '任务会优先使用这条旧凭据；若已过期，可能导致积分任务失败。';
  static const String accountClearLegacyPoints = '清除历史积分凭据';
  static const String accountClearLegacyPointsTitle = '清除历史积分凭据？';
  static const String accountClearLegacyPointsMessage =
      '只清除旧的 1,5 积分凭据，不影响当前登录、设备与钱包。';
  static const String accountClearLegacyPointsDone = '已清除历史积分凭据';
  static const String accountClearLegacyPointsFailed = '清除失败：';

  // ============================ 设置 ============================
  static const String settingsSection = '设置';
  static const String settingsAppearance = '外观';
  static const String settingsAppearanceSubtitle = '主题色、动态取色、深色模式与纯黑';
  static const String settingsWater = '水量显示与兑换比例';
  static const String settingsWaterHidden = '已隐藏预估水量';
  static const String settingsUpdate = '应用更新';
  static const String settingsNotification = '通知与实时更新';
  static const String settingsNotificationSubtitle =
      '通知权限；动态岛/实时更新开关由系统控制';
  static const String settingsAbout = '关于';
  static const String settingsAboutSubtitle = '版本、开源地址与免责声明';

  // ============================ 外观 ============================
  static const String appearanceTitle = '外观';
  static const String appearanceSeedColor = '主题色';
  static const String appearanceSeedColorSubtitle = '选择应用使用的种子色';
  static const String appearanceSeedSheetTitle = '选择主题色';
  static const String appearanceSeedSelected = '已选择';
  static const String appearanceDynamicColor = '动态取色';
  static const String appearanceDynamicColorSubtitle = '跟随系统壁纸颜色（Android 12+）';
  static const String appearanceDynamicUnsupported =
      '当前系统不支持动态取色（需要 Android 12 及以上），开关已禁用。';
  static const String appearanceDynamicActive = '已开启：主题色由系统壁纸决定，种子色暂不生效。';
  static const String appearanceDarkMode = '深色模式';
  static const String appearanceBlack = '纯黑';
  static const String appearanceBlackSubtitle = '深色模式下使用纯黑背景，更省电';
  static const String appearanceBlackDisabled = '仅在深色模式下生效';
  static const String appearanceSystem = '跟随系统';
  static const String appearanceLight = '浅色';
  static const String appearanceDark = '深色';
  static const String appearanceSeedBlue = '青蓝';
  static const String appearanceSeedIndigo = '靛蓝';
  static const String appearanceSeedPurple = '紫色';
  static const String appearanceSeedPink = '玫红';
  static const String appearanceSeedOrange = '橙色';
  static const String appearanceSeedGreen = '绿色';
  static const String appearanceSeedSlate = '石板灰';

  // ============================ 水量显示与兑换比例 ============================
  static const String waterTitle = '水量显示与兑换比例';
  static const String waterVisible = '显示预估水量';
  static const String waterVisibleSubtitle = '关闭后首页、统计与完成通知不再显示预估水量';
  static const String waterRatioSection = '金额与水量的换算比例';
  static const String waterAmountLabel = '金额（元）';
  static const String waterAmountHint = '例如 0.16';
  static const String waterVolumeLabel = '对应水量（ml）';
  static const String waterVolumeHint = '例如 500';
  static const String waterRestoreDefault = '恢复默认比例';
  static const String waterDefaultHint = '默认 0.16 元对应 500 ml。';
  static const String waterExplanation =
      '适用于全部账号和设备，只影响首页、消费统计和完成通知中的预估水量，不改变实际消费金额；'
      '历史水量也按当前比例重新估算。冷热水单价不同的设备混用时，建议关闭显示。';
  static const String waterSaved = '水量设置已保存';
  static const String waterSaveFailed = '保存失败：';

  /// `${amount}` 元对应 `${volume}` ml。
  static String waterSummary(String amount, String volume) =>
      '¥$amount 对应 $volume ml · 统一比例';

  // ============================ 自动任务 ============================
  static const String autoTaskTitle = '自动任务';
  static const String autoTaskSectionSubtitle = '每天定时运行签到与积分任务';
  static const String autoTaskDescription = '每天运行全部账号的签到和积分任务。';
  static const String autoTaskEnable = '自动积分任务';
  static const String autoTaskOff = '已关闭';
  static const String autoTaskPendingAuth = '待授权';
  static const String autoTaskTime = '每日执行时间';
  static const String autoTaskExactAlarmNeeded = '允许设置闹钟与提醒后，即可按时运行。';
  static const String autoTaskAllowExactAlarm = '允许定时执行';
  static const String autoTaskBattery = '忽略电池优化';
  static const String autoTaskBatteryDone = '已忽略电池优化';
  static const String autoTaskBatteryHint = '部分系统会限制后台定时任务；忽略电池优化可提高按时运行的概率。';
  static const String autoTaskExplanation =
      '自动任务在设定时间由系统闹钟触发，即使应用未打开也会运行；运行结果与手动运行一致，'
      '仍受积分任务风险与官方频率限制影响。';
  static const String autoTaskLoadFailed = '自动任务设置加载失败';
  static const String autoTaskLoadFailedMessage = '请检查系统设置后重试。';
  static const String autoTaskSaveFailed = '保存自动任务设置失败：';
  static const String autoTaskTimeSaved = '执行时间已保存';
  static const String autoTaskOpenSettingsFailed = '无法打开系统设置：';

  static String autoTaskEveryDay(String time) => '每天 $time';

  static String autoTaskTimeOf(int hour, int minute) =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  // ============================ 应用更新 ============================
  static const String updateTitle = '应用更新';
  static const String updateCurrentVersion = '当前版本';
  static const String updateCheck = '检查更新';
  static const String updateChecking = '正在检查更新…';
  static const String updatePolicy = '自动检查更新';
  static const String updatePolicyOff = '关闭';
  static const String updatePolicyOnOpen = '每次打开应用时（推荐）';
  static const String updatePolicyDaily = '每天一次';
  static const String updatePolicyWeekly = '每周一次';
  static const String updatePolicySheetMessage =
      '默认每次打开应用时检查一次；选择「稍后」后 24 小时内不再弹出提示。';
  static const String updatePolicySaved = '自动检查频率已保存';
  static const String updateSource = '更新源';
  static const String updateSourceAuto = '自动（两源取较高版本）';
  static const String updateSourceGithub = 'GitHub Releases';
  static const String updateSourceGitee = 'Gitee Releases（默认）';
  static const String updateSourceHint =
      '默认使用 Gitee；自动会依次尝试 GitHub 与 Gitee（每源约 8 秒），两源都成功时取版本更高者。';
  static const String updateSourceSaved = '更新源已保存';
  static const String updateAvailableTitle = '发现新版本';
  static const String updateNotesFallback = '暂无更新说明。';
  static const String updateGoDownload = '前往下载';
  static const String updateLater = '稍后';
  static const String updateNoUpdateTitle = '检查更新';
  static const String updateKnow = '知道了';
  static const String updateLatest = '已是最新正式版';
  static const String updateFailed = '检查更新失败：';
  static const String updateCheckFailed = '检查失败，可点击重试';
  static const String updateExternal = '下载与 SHA-256 校验在本应用内完成；安装由系统安装器确认后执行。';
  static const String updateStatusIdle = '未检查';
  static const String updatePolicyTitle = '自动检查更新';
  static const String updateDownloadAndInstall = '下载并安装';
  static const String updateCancelDownload = '取消下载';
  static const String updateRetry = '重试';
  static const String updateInstall = '安装更新';
  static const String updateOpenInstallSettings = '去允许安装';
  static const String updateDownloading = '正在下载安装包…';
  static const String updateVerifying = '正在校验安装包…';
  static const String updateDownloadReady = '下载完成，可以安装';
  static const String updateDownloadFailed = '下载失败：';
  static const String updateDownloadUnavailable = '这个版本没有可下载的安装包，请打开发布页。';
  static const String updateDownloadCancelled = '已取消下载';
  static const String updateInstallOpened = '已打开系统安装器';
  static const String updateInstallHint = '安装前会校验包名、版本号与签名；系统安装器还会再次向你确认。';
  static const String updateReleasePage = '打开发布页';

  static String updateVersionLabel(String version) => '当前版本 v$version';

  /// 关于页版本行：版本号 + 上游出处（R1 改名后固定写法）。
  static String aboutVersionLine(String version) =>
      '$version · 基于 life-798（MIT）修改';

  static String updateStatusAvailable(String version) => '发现新版本 v$version';

  static String updateAvailableTitleOf(String version) => '发现新版本 v$version';

  // ============================ 关于 ============================
  static const String aboutTitle = '关于';
  static const String aboutVersion = '版本';
  static const String aboutProject = '上游项目';
  static const String aboutProjectValue = 'github.com/nocookies111/life-798';
  static const String aboutProjectUrl =
      'https://github.com/nocookies111/life-798';
  static const String aboutLicense = '许可证';
  static const String aboutLicenseValue = 'GPL-3.0';
  static const String aboutContact = '问题与权利方联系';
  static const String aboutContactValue = 'GitHub Issues · 收到通知后会及时处理';
  static const String aboutContactUrl =
      'https://github.com/xingyiliu615/dayu-tames-the-floods/issues';
  static const String aboutDisclaimerTitle = '免责声明';
  static const String aboutDisclaimer =
      '本项目为非官方客户端，与慧生活798服务提供方无关；按现状提供，不对可用性、准确性或使用结果作保证，'
      '使用风险由使用者自行承担。请仅使用你本人有权访问的账户与设备，并遵守相关服务规则。';
  static const String aboutLinkFailed = '打开链接失败：';

  static String seedColorName(int index) => switch (index) {
    0 => appearanceSeedBlue,
    1 => appearanceSeedIndigo,
    2 => appearanceSeedPurple,
    3 => appearanceSeedPink,
    4 => appearanceSeedOrange,
    5 => appearanceSeedGreen,
    _ => appearanceSeedSlate,
  };
}
