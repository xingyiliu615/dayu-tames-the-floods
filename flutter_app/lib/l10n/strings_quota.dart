// 额度详情（钱包 / 积分）文案。
abstract final class QuotaStrings {
  static const String title = '额度详情';
  static const String walletSegment = '钱包';
  static const String scoreSegment = '积分';

  // ============================ 钱包 ============================
  static const String walletSection = '钱包余额';
  static const String walletSelect = '选择钱包';
  static const String walletEmpty = '暂无可充值钱包';
  static const String walletEmptyMessage = '当前账号没有可用钱包，请下拉刷新或稍后再试。';
  static const String balanceLabel = '余额';
  static const String walletLoadFailed = '钱包加载失败';

  static const String missingTokenTitle = '需要用水登录';
  static const String missingTokenMessage =
      '钱包与充值使用用水登录信息，请先在「我的」页为当前账号完成用水登录。';
  static const String missingTokenAction = '前往账户管理';

  static const String rechargeSection = '支付宝充值';
  static const String rechargeSelect = '选择充值金额';
  static const String rechargeEmpty = '该钱包暂无充值产品';
  static const String rechargeButton = '充值';
  static const String rechargeSelectHint = '请选择充值金额';
  static const String rechargeConfirmTitle = '确认充值';
  static const String rechargeConfirmHint = '确认后将前往支付宝完成付款。';
  static String rechargeConfirmWallet(String name) => '钱包：$name';
  static String rechargeConfirmAmount(String price) => '充值金额：$price';
  static const String rechargeConfirmAction = '确认并前往支付宝';
  static const String rechargePreparing = '正在创建充值订单…';
  static const String rechargeOpening = '正在打开支付宝…';
  static const String rechargeAwaiting = '正在等待支付结果，返回应用后会自动核对订单…';
  static const String rechargeCheck = '查询本次充值结果';
  static const String rechargeChecking = '正在查询充值订单…';
  static const String rechargeInstallHint =
      '若设备未安装支付宝，请先安装后重试；如已付款但未确认，请点击「查询本次充值结果」。';
  static const String rechargeCancelled = '已取消支付';
  static const String rechargeCheckFailed = '查询充值订单失败，请稍后重试';
  static const String rechargeRefreshFailed = '充值结果已返回，但余额刷新失败，请下拉刷新。';

  // ============================ 积分 ============================
  static const String scoreOverview = '积分概览';
  static const String scoreTotalLabel = '已获取可用积分合计';
  static String scoreAccountsReady(int ready, int total) =>
      '$ready/$total 个账号已获取';
  static const String scoreLoading = '加载中…';
  static const String scoreUnavailable = '暂不可用';
  static const String scoreLoadFailed = '积分加载失败';
  static const String scoreEmptyTitle = '暂无可查询账号';
  static const String scoreEmptyMessage = '请先登录账号，完成后即可查看积分与接水记录。';
  static const String scoreRecent = '最近记录';
  static const String scoreTotalScoreLabel = '累计积分';
  static String scoreValid(String moneyText) => '可用 · $moneyText';
  static String scoreMoreLogs(int remaining) => '查看更多记录（剩余 $remaining 条）';
  static String scoreAllLogs(int count) => '已展示 $count 条最近记录';

  static const String exchangeTitle = '积分兑换';
  static const String exchangeTarget = '兑换到：';
  static String exchangeAvailable(int score) => '可用积分：$score';
  static String exchangePerUnit(int score, String money) =>
      '$score 积分兑 $money / 份';
  static const String exchangeDialogTitle = '确认积分兑换';
  static const String exchangeQuantity = '份数';
  static const String exchangeDecrease = '−';
  static const String exchangeIncrease = '＋';
  static String exchangeMax(int available, int max) =>
      '可用积分：$available，最多 $max 份';
  static String exchangeTotal(int total, String money) =>
      '合计消耗 $total 积分，兑换 $money';
  static String exchangeInvalid(int max) => '请输入 1～$max 之间的整数份数';
  static const String exchangeConfirm = '确认兑换';
  static const String exchangeInProgress = '正在兑换并更新余额，请稍候…';
  static const String exchangeNoWallet = '请先在钱包中选择兑换钱包。';
  static const String exchangeUnavailable = '暂不可兑换，请下拉刷新后重试。';
  static const String exchangeTargetWallet = '兑换钱包';
}
