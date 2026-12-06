// 登录页的中文文案。页面禁止硬编码用户可见字符串。
//
// F1：全应用只有一种登录（短信登录）。核对源码（LoginActivity.kt:116,145 与
// LoginApiImpl.kt:36,46）确认两个旧入口都调用 IlifeApi.login(..., asApp = true)，
// 只写入 appToken；积分接口只校验 Authorization，因此不再出现「用水登录/积分登录」二分。
abstract final class LoginStrings {
  static const String title = '登录账户';
  static const String reloginTitle = '重新登录';
  static const String subtitle = '用手机号短信登录，额度、积分与任务随登录可用。';

  static const String action = '登录';
  static const String confirm = '确定';
  static const String confirmAndLogin = '确定并登录';

  // ============================ 三级步骤 ============================
  static const String stepPhoneTitle = '输入手机号';
  static const String stepPhoneDescription = '用于接收短信验证码；号码只在本机校验，不会写入日志。';
  static const String stepCaptchaTitle = '输入图形验证码';
  static const String stepCaptchaDescription = '填写图片中的数字，用来确认本次操作由你发起。';
  static const String stepSmsTitle = '输入短信验证码';
  static const String stepSmsDescription = '短信已发送，请填写收到的数字验证码。';

  static String stepOf(int current, int total) => '第 $current 步，共 $total 步';
  static const String stepDone = '已完成';
  static const String stepPending = '待填写';
  static const String stepPhoneShort = '手机号';
  static const String stepCaptchaShort = '图形码';
  static const String stepSmsShort = '短信码';
  static const String schemePreview = '登录页设计方案（仅调试版）';
  static const String backStep = '返回上一步';
  static const String backToPhone = '返回手机号';
  static const String cancelLogin = '取消登录';
  static const String changePhone = '修改手机号';
  static String sentTo(String maskedPhone) =>
      maskedPhone.isEmpty ? stepSmsDescription : '验证码已发送至 $maskedPhone。';

  static const String phoneLabel = '手机号';
  static const String phoneHint = '请输入 11 位手机号';
  static const String phoneError = '手机号应为 11 位，且以 1 开头';
  static const String phoneRequired = '请输入手机号';

  static const String captchaLabel = '图形验证码';
  static const String captchaRefresh = '刷新图形验证码';
  static const String captchaPlaceholder = '点击右侧按钮加载';
  static const String captchaLoaded = '图形码已加载，请填写后发送短信';
  static const String graphCodeLabel = '填写图形验证码';
  static const String graphCodeHint = '输入图片中的数字';
  static const String graphCodeError = '请输入图形验证码';

  static const String sendSms = '发送短信验证码';
  static const String resendSms = '重新发送';
  static const String smsCodeLabel = '短信验证码';
  static const String smsCodeHint = '请输入短信中的验证码';
  static const String smsCodeError = '请输入短信验证码';
  static const String smsSent = '短信已发送，请查收';

  static const String processing = '处理中…';
  static const String successFallback = '登录成功';
  static const String captchaFailed = '获取图形码失败：';
  static const String captchaInvalid = '图形码为空，请刷新后重试';
  static const String sendFailed = '发送短信失败：';
  static const String failed = '登录失败：';
  static const String hintCaptcha = '输入手机号并刷新图形验证码';
  static const String hintSend = '填写图形验证码并获取短信';
  static const String hintCode = '填写短信验证码';
  static const String privacyNote = '手机号只用于接收验证码，不会写入日志或本地缓存。';

  static String cooldown(int seconds) => '请 $seconds 秒后再发送';

  static String resendCountdown(int seconds) => '$resendSms（$seconds 秒）';

  static String reloginHint(String maskedPhone) =>
      '正在为 $maskedPhone 重新登录，请再次输入该手机号并接收验证码。';
}
