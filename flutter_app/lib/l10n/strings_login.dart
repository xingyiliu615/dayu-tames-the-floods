// 登录页的中文文案。页面禁止硬编码用户可见字符串。
abstract final class LoginStrings {
  static const String title = '登录账户';
  static const String subtitle = '先完成用水登录，即可接水和使用钱包；积分登录可稍后添加。';

  static const String waterDescription = '接水、钱包和 App 积分任务需要此项登录';
  static const String pointsDescription = '可选：补充积分能力，无需支付宝小程序授权';
  static const String waterAction = '完成用水登录';
  static const String pointsAction = '完成积分登录';
  static const String waterTitle = '用水登录';
  static const String pointsTitle = '积分登录';

  static const String reloginWaterTitle = '重新完成用水登录';
  static const String reloginPointsTitle = '重新完成积分登录';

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
