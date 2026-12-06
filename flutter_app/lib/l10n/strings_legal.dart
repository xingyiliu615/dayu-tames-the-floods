// 首次启动「使用须知 / 欢迎登录」的中文文案。页面与组件禁止硬编码用户可见字符串。
//
// 条款正文不在本文件：它是 assets/legal/*.md 中的完整文档（单一来源），
// 本文件只放标题、按钮、摘要与错误提示。
abstract final class LegalStrings {
  // ============================ 通用 ============================
  static const String disclaimerTitle = '免责声明与使用条款';
  static const String privacyTitle = '隐私说明';
  static const String licensesTitle = '许可与来源';
  static const String aboutLicensesValue = '第三方软件许可证';
  static const String docVersionPrefix = '条款版本：';
  static const String docUpdatedPrefix = '更新日期：';

  /// 阅读页标题：显示文档名 + 版本，便于用户确认自己读过哪一版。
  static String docTitle(String title, String version) => '$title（v$version）';

  static const String loadFailed = '文本加载失败';
  static const String loadFailedMessage = '请重新打开本页；若仍失败，请重新安装应用。';

  // ============================ 使用须知（全屏） ============================
  static const String noticeTitle = '使用须知';
  static const String noticeSubtitle = '请先阅读以下要点。点「同意并继续」后才会联网与进入应用。';

  static const String summaryNonOfficial = '非官方软件';
  static const String summaryNonOfficialBody =
      '本应用是第三方客户端，与「慧生活798」服务提供方无关，也未获得其授权或认可。';

  static const String summaryAccount = '只能用你自己的账号和设备';
  static const String summaryAccountBody =
      '请只使用你本人有权访问的账户与设备，并遵守服务提供方的规则；不得用于侵害他人权益。';

  static const String summaryServer = '服务方可能限制账号或积分';
  static const String summaryServerBody =
      '服务方可能限制、封禁账号，扣除、清零或冻结积分，或变更、关闭接口，后果由你自行承担。';

  static const String summaryTasks = '积分任务有风险';
  static const String summaryTasksBody =
      '请求成功不等于到账。目前"积分冻结""提示成功但未到账"等问题仍未解决，原因尚未确认；'
      '出现异常请停止任务并向官方核实。';

  static const String summaryData = '数据只保存在本机';
  static const String summaryDataBody = '账号、设备与统计只保存在这台手机上，不会发送给本应用的开发者。';

  static const String summaryNetwork = '联网与权限';
  static const String summaryNetworkBody =
      '同意后，应用才会访问服务提供方网关与 GitHub 检查更新。相机、通知等权限在用到时才会申请。';

  static const String summaryAsIs = '按现状提供';
  static const String summaryAsIsBody =
      '本应用按现状提供，不对可用性、结果或收益作保证；法律规定不得免除的责任不受限制。';

  static const String viewFullDisclaimer = '查看完整条款';
  static const String viewFullPrivacy = '查看完整隐私说明';
  static const String agree = '同意并继续';
  static const String disagree = '不同意并退出';

  static const String disagreeDialogTitle = '退出应用？';
  static const String disagreeDialogMessage =
      '不同意使用须知就无法使用本应用。点「退出」将关闭应用；下次打开时会再次显示本页。';
  static const String disagreeDialogConfirm = '退出';
  static const String disagreeDialogCancel = '返回阅读';

  static const String noticeLabel = '使用须知';
  static const String noticeSemantics = '使用须知，需要滚动阅读，共 7 条要点';

  // ============================ 欢迎 / 登录引导 ============================
  static const String welcomeTitle = '欢迎使用';
  static const String welcomeBody = '用手机号短信登录后，即可查看额度与消费统计、控制饮水设备并运行积分任务。';
  static const String welcomeLoginTitle = '登录账户';
  static const String welcomeLoginBody = '手机号 → 图形验证码 → 短信验证码，三步完成登录。';
  static const String welcomeLoginCta = '使用手机号登录';
  static const String welcomeLater = '暂不登录，先看看';
  static const String welcomeLaterMessage = '未登录也可以先浏览界面；登录入口在「我的」页。';
  static const String welcomePrivacyLink = '阅读隐私说明';

  // ============================ 关于页 ============================
  static const String aboutLegalSection = '法律信息';
  static const String aboutNotice = '使用须知';
  static const String aboutPrivacy = '隐私说明';
  static const String aboutLicenses = '开源许可';
  static const String aboutLicenseSources = '许可与来源';
  static const String aboutLicenseSourcesValue = 'GPL-3.0、上游 MIT 与第三方组件';
  static const String aboutConsentStatus = '已同意条款版本 v';
  static const String aboutConsentAtPrefix = '同意时间：';
  static const String aboutWithdraw = '撤回同意并退出';
  static const String aboutWithdrawTitle = '撤回同意？';
  static const String aboutWithdrawMessage =
      '撤回后会清除本机的同意记录并退出应用；下次打开时需要重新阅读并同意使用须知。'
      '账号与设备数据不会因此删除，可在系统设置中清除数据或卸载应用。';
  static const String aboutWithdrawConfirm = '撤回并退出';
  static const String aboutConsentMissing = '尚未记录同意（本机数据被清除后会出现）';

  /// 同意时间按本地时间显示到分钟。
  static String consentAt(DateTime time) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${time.year}-${two(time.month)}-${two(time.day)} '
        '${two(time.hour)}:${two(time.minute)}';
  }
}
