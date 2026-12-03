// 消费记录页文案。
abstract final class ConsumptionStrings {
  static const String title = '消费记录';
  static const String accountSection = '查询账号';
  static const String accountSheetTitle = '选择查询账号';
  static const String accountCurrent = '当前账号';
  static const String accountNoApp = '完成用水登录后可查看接水记录';
  static const String accountSwitch = '切换账号';

  static const String loading = '正在加载接水记录…';
  static const String loadFailedTitle = '接水记录加载失败';
  static const String loadFailedMessage = '请检查网络后重试。';
  static const String retry = '重试';
  static const String emptyTitle = '暂无接水记录';
  static const String emptyMessage = '已完成接水后，消费记录会显示在这里。';
  static const String noAccountsTitle = '没有可查询的账号';
  static const String noAccountsMessage = '请先在「我的」页完成用水登录，再查看文章记录。';

  static const String loadMore = '加载更多账单';
  static const String loadingMore = '正在加载账单…';
  static const String loadMoreFailed = '加载更多失败，请重试';
  static const String pageInfoFallback = '仅显示接水消费';

  static const String paymentLoading = '金额加载中…';
  static const String paymentUnavailable = '金额暂不可用';
  static const String paymentLoadingFailed = '支付明细获取失败，请重试';
  static const String paymentRetry = '重试';
  static const String detailsOpen = '查看支付明细';
  static const String detailsClose = '收起支付明细';
  static const String detailsLoading = '正在加载支付明细…';
  static const String totalLabel = '本次总花费';
  static const String noCharge = '本笔账单未产生扣费';
  static const String waterLabel = '估算水量';
  static const String note = '接水记录包含积分与金额支付，不代表完整钱包收支。';
}
