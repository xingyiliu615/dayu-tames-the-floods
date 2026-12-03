// 消费记录页视图状态：按账号翻页 + 每笔支付明细。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/data/app_error.dart';
import 'package:water_widget/data/generated/bridge_api.g.dart';

enum ConsumptionStatus { loading, error, empty, data }

@immutable
class BillDetailState {
  const BillDetailState({this.loading = false, this.error = '', this.payment});

  final bool loading;
  final String error;
  final BillRecord? payment;
}

@immutable
class ConsumptionState {
  const ConsumptionState({
    this.status = ConsumptionStatus.loading,
    this.accounts = const <AccountSummary>[],
    this.selectedAccountId = '',
    this.bills = const <BillRecord>[],
    this.page = 0,
    this.hasMore = false,
    this.message = '',
    this.loadingMore = false,
    this.loadMoreError = '',
    this.error,
    this.details = const <String, BillDetailState>{},
  });

  final ConsumptionStatus status;
  final List<AccountSummary> accounts;
  final String selectedAccountId;
  final List<BillRecord> bills;
  final int page;
  final bool hasMore;
  final String message;
  final bool loadingMore;
  final String loadMoreError;
  final AppError? error;
  final Map<String, BillDetailState> details;

  AccountSummary? get selectedAccount {
    for (final account in accounts) {
      if (account.accountId == selectedAccountId) return account;
    }
    return accounts.isEmpty ? null : accounts.first;
  }

  bool get hasData => bills.isNotEmpty;

  ConsumptionState copyWith({
    ConsumptionStatus? status,
    List<AccountSummary>? accounts,
    String? selectedAccountId,
    List<BillRecord>? bills,
    int? page,
    bool? hasMore,
    String? message,
    bool? loadingMore,
    String? loadMoreError,
    AppError? error,
    bool clearError = false,
    Map<String, BillDetailState>? details,
  }) {
    return ConsumptionState(
      status: status ?? this.status,
      accounts: accounts ?? this.accounts,
      selectedAccountId: selectedAccountId ?? this.selectedAccountId,
      bills: bills ?? this.bills,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      message: message ?? this.message,
      loadingMore: loadingMore ?? this.loadingMore,
      loadMoreError: loadMoreError ?? this.loadMoreError,
      error: clearError ? null : (error ?? this.error),
      details: details ?? this.details,
    );
  }
}
