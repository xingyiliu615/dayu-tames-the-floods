// 我的页视图状态：账号列表 + 水量设置摘要 + 四种状态。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/data/app_error.dart';
import 'package:water_widget/data/generated/bridge_api.g.dart';

enum MeStatus {
  /// 首次加载，无数据。
  loading,

  /// 加载失败且无上一次数据。
  error,

  /// 没有任何账号。
  empty,

  /// 有账号数据。
  data,
}

@immutable
class MeState {
  const MeState({
    this.status = MeStatus.loading,
    this.accounts = const <AccountSummary>[],
    this.waterUsage,
    this.autoTask,
    this.error,
    this.busyAccountId,
    this.checkingIds = const <String>{},
  });

  final MeStatus status;
  final List<AccountSummary> accounts;

  /// 首页「水量显示与兑换比例」条目的摘要；读取失败时为 null（不影响账号列表）。
  final WaterUsageSettingsData? waterUsage;

  /// 「自动任务」条目的摘要；读取失败时为 null（不影响账号列表）。
  final AutoTaskSettingsData? autoTask;

  /// 页面级错误：无数据时为失败原因；有数据时表示最近一次刷新失败。
  final AppError? error;

  /// 正在切换/删除的账号（防止重复点击）。
  final String? busyAccountId;

  /// 正在检查登录状态的账号。
  final Set<String> checkingIds;

  bool get hasAccounts => accounts.isNotEmpty;

  bool get hasRefreshError =>
      status != MeStatus.loading && error != null && hasAccounts;

  bool isBusy(String accountId) => busyAccountId == accountId;

  bool isChecking(String accountId) => checkingIds.contains(accountId);

  AccountSummary? get currentAccount {
    for (final account in accounts) {
      if (account.isCurrent) return account;
    }
    return null;
  }

  MeState copyWith({
    MeStatus? status,
    List<AccountSummary>? accounts,
    WaterUsageSettingsData? waterUsage,
    AutoTaskSettingsData? autoTask,
    AppError? error,
    bool clearError = false,
    String? busyAccountId,
    bool clearBusy = false,
    Set<String>? checkingIds,
  }) {
    return MeState(
      status: status ?? this.status,
      accounts: accounts ?? this.accounts,
      waterUsage: waterUsage ?? this.waterUsage,
      autoTask: autoTask ?? this.autoTask,
      error: clearError ? null : (error ?? this.error),
      busyAccountId: clearBusy ? null : (busyAccountId ?? this.busyAccountId),
      checkingIds: checkingIds ?? this.checkingIds,
    );
  }
}

/// 账号操作结果：页面据此展示 SnackBar。
@immutable
class MeActionResult {
  const MeActionResult({this.message = '', this.isError = false});

  final String message;
  final bool isError;
}
