// 「我的」页与设置二级页的中文文案。页面禁止硬编码用户可见字符串。
abstract final class MeStrings {
  static const String meTitle = '我的';
  static const String meLoadFailed = '账号信息加载失败';
  static const String meLoadFailedMessage = '请检查网络后重试。';
  static const String meRefreshFailed = '刷新失败，显示的是上一次的数据。';

  // ============================ 账号 ============================
  static const String currentAccount = '当前账号';
  static const String currentAccountNoLogin = '尚未完成用水登录';
  static const String currentAccountNoLoginHint =
      '添加账号并完成用水登录后，即可接水和使用钱包。';
  static const String accountSection = '账号管理';
  static const String accountSectionHint = '切换账号只在这里进行，首页不提供账号切换。';
  static const String accountAdd = '添加账号';
  static const String accountEmptyTitle = '还没有账号';
  static const String accountEmptyMessage = '用手机号短信登录，添加第一个账号。';
  static const String accountWaterLogin = '用水登录';
  static const String accountPointsLogin = '积分登录';
  static const String accountRelogin = '重新登录';
  static const String accountCheckStatus = '检查登录状态';
  static const String accountCheckingStatus = '正在检查登录状态…';
  static const String accountMenu = '账号菜单';
  static const String accountCopyWater = '复制用水登录信息';
  static const String accountCopyPoints = '复制积分登录信息';
  static const String accountCopyTitle = '复制敏感登录信息？';
  static const String accountCopyConfirm = '复制';
  static const String accountCopyMessage =
      '将通过系统剪贴板复制登录凭据，请勿发送给他人或粘贴到不可信应用。';
  static const String accountCopied = '已复制敏感凭据';
  static const String accountDelete = '删除账号';
  static const String accountDeleteTitle = '删除账号？';
  static const String accountDeleteMessage =
      '将从此手机移除该账号的登录信息与设备记录，不影响官方账号。';
  static const String accountDeleted = '账号已删除';
  static const String accountSwitched = '已切换当前账号';
  static const String accountSwitchFailed = '切换账号失败：';
  static const String accountDeleteFailed = '删除账号失败：';
  static const String accountCheckFailed = '检查登录状态失败：';
  static const String accountCopyFailed = '复制失败：';
  static const String accountBusy = '正在切换，请稍候…';

  // ============================ 设置 ============================
  static const String settingsSection = '设置';
  static const String settingsAppearance = '外观';
  static const String settingsAppearanceSubtitle = '主题色、动态取色、深色模式与纯黑';
  static const String settingsWater = '水量显示与兑换比例';
  static const String settingsWaterHidden = '已隐藏预估水量';
  static const String settingsUpdate = '应用更新';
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
  static const String appearanceDynamicActive =
      '已开启：主题色由系统壁纸决定，种子色暂不生效。';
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

  // ============================ 应用更新 ============================
  static const String updateTitle = '应用更新';
  static const String updateCurrentVersion = '当前版本';
  static const String updateCheck = '检查更新';
  static const String updateChecking = '正在检查更新…';
  static const String updatePolicy = '自动检查更新';
  static const String updatePolicyOff = '关闭';
  static const String updatePolicyOnOpen = '每次打开应用';
  static const String updatePolicyDaily = '每天一次';
  static const String updatePolicyWeekly = '每周一次';
  static const String updatePolicySheetMessage = '打开应用时，按所选频率检查新版本。';
  static const String updatePolicySaved = '自动检查频率已保存';
  static const String updateAvailableTitle = '发现新版本';
  static const String updateNotesFallback = '前往发布页查看更新内容并下载安装包。';
  static const String updateGoDownload = '前往下载';
  static const String updateLater = '稍后';
  static const String updateNoUpdateTitle = '检查更新';
  static const String updateKnow = '知道了';
  static const String updateLatest = '已是最新正式版';
  static const String updateFailed = '检查更新失败：';
  static const String updateCheckFailed = '检查失败，可点击重试';
  static const String updateExternal = '下载与安装由系统浏览器完成（沿用原有流程，应用内不下载 APK）。';
  static const String updateStatusIdle = '未检查';
  static const String updatePolicyTitle = '自动检查更新';

  static String updateVersionLabel(String version) => '当前版本 v$version';

  static String updateStatusAvailable(String version) => '发现新版本 v$version';

  static String updateAvailableTitleOf(String version) => '发现新版本 v$version';

  // ============================ 关于 ============================
  static const String aboutTitle = '关于';
  static const String aboutVersion = '版本';
  static const String aboutProject = '开源地址';
  static const String aboutProjectValue = 'github.com/nocookies111/life-798';
  static const String aboutProjectUrl = 'https://github.com/nocookies111/life-798';
  static const String aboutLicense = '许可证';
  static const String aboutLicenseValue = 'GPL-3.0';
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
