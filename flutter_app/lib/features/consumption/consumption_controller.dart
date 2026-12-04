// 消费记录 view-model：按账号翻页、加载更多与逐笔支付明细。
//
// 账单过滤（type=91/cata=6/status=3）、分页 hasMore 与金额/水量格式化全部在 Kotlin。
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dayu_zhishui/data/account_revision.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/result.dart';
import 'package:dayu_zhishui/features/consumption/consumption_state.dart';

final consumptionControllerProvider =
    NotifierProvider.autoDispose<ConsumptionController, ConsumptionState>(
      ConsumptionController.new,
    );

class ConsumptionController extends Notifier<ConsumptionState> {
  int _generation = 0;
  bool _started = false;

  @override
  ConsumptionState build() {
    ref.listen<int>(accountRevisionProvider, (previous, next) {
      if (next != previous) unawaited(load());
    });
    return const ConsumptionState();
  }

  void ensureLoaded() {
    if (_started) return;
    _started = true;
    scheduleMicrotask(() => unawaited(load()));
  }

  Future<void> load() async {
    final generation = ++_generation;
    state = state.copyWith(
      status: ConsumptionStatus.loading,
      bills: const <BillRecord>[],
      details: const <String, BillDetailState>{},
      page: 0,
      hasMore: false,
      message: '',
      loadingMore: false,
      loadMoreError: '',
      clearError: true,
    );
    final result = await ref.read(accountRepositoryProvider).listAccounts();
    if (!ref.mounted || generation != _generation) return;
    final accounts = result.valueOrNull;
    if (accounts == null) {
      state = state.copyWith(
        status: ConsumptionStatus.error,
        error: result.errorOrNull,
      );
      return;
    }
    final appAccounts = accounts
        .where((account) => account.hasAppToken)
        .toList(growable: false);
    if (appAccounts.isEmpty) {
      state = state.copyWith(
        status: ConsumptionStatus.empty,
        accounts: const <AccountSummary>[],
        selectedAccountId: '',
        bills: const <BillRecord>[],
      );
      return;
    }
    var selected = appAccounts.first;
    for (final account in appAccounts) {
      if (account.isCurrent) {
        selected = account;
        break;
      }
    }
    state = state.copyWith(
      accounts: appAccounts,
      selectedAccountId: selected.accountId,
      status: ConsumptionStatus.loading,
    );
    await _loadPage(generation, selected.accountId, 0);
  }

  Future<void> refresh() => load();

  Future<void> selectAccount(AccountSummary account) async {
    if (account.accountId == state.selectedAccountId) return;
    final generation = ++_generation;
    state = state.copyWith(
      selectedAccountId: account.accountId,
      status: ConsumptionStatus.loading,
      bills: const <BillRecord>[],
      details: const <String, BillDetailState>{},
      page: 0,
      hasMore: false,
      message: '',
      loadingMore: false,
      loadMoreError: '',
      clearError: true,
    );
    await _loadPage(generation, account.accountId, 0);
  }

  Future<void> loadMore() async {
    if (state.loadingMore || !state.hasMore) return;
    if (state.status != ConsumptionStatus.data &&
        state.status != ConsumptionStatus.empty) {
      return;
    }
    final generation = _generation;
    state = state.copyWith(loadingMore: true, loadMoreError: '');
    await _loadPage(generation, state.selectedAccountId, state.page + 1);
  }

  Future<void> _loadPage(int generation, String accountId, int page) async {
    final result = await ref
        .read(statsRepositoryProvider)
        .loadBills(accountId, page);
    if (!ref.mounted || generation != _generation) return;
    switch (result) {
      case Err(:final error):
        if (page == 0) {
          state = state.copyWith(
            status: ConsumptionStatus.error,
            error: error,
            loadingMore: false,
          );
        } else {
          state = state.copyWith(
            loadingMore: false,
            loadMoreError: error.message,
          );
        }
      case Ok(:final value):
        final merged = _merge(
          page == 0 ? const <BillRecord>[] : state.bills,
          value.records,
        );
        state = state.copyWith(
          status: merged.isEmpty && !value.hasMore
              ? ConsumptionStatus.empty
              : ConsumptionStatus.data,
          bills: merged,
          page: page,
          hasMore: value.hasMore,
          message: value.message,
          loadingMore: false,
          loadMoreError: '',
          clearError: true,
        );
        for (final bill in value.records) {
          unawaited(_loadPayment(generation, accountId, bill.id));
        }
    }
  }

  /// 页面展开某笔或首次构建时调用；已加载/加载中直接返回。
  Future<void> ensurePayment(String billId) async {
    await _loadPayment(_generation, state.selectedAccountId, billId);
  }

  Future<void> _loadPayment(
    int generation,
    String accountId,
    String billId,
  ) async {
    if (accountId.isEmpty) return;
    final existing = state.details[billId];
    if (existing != null && (existing.loading || existing.payment != null)) {
      return;
    }
    _setDetail(billId, const BillDetailState(loading: true));
    final result = await ref
        .read(statsRepositoryProvider)
        .loadBillPayment(accountId, billId);
    if (!ref.mounted || generation != _generation) return;
    switch (result) {
      case Ok(:final value):
        _setDetail(billId, BillDetailState(payment: value));
      case Err(:final error):
        _setDetail(billId, BillDetailState(error: error.message));
    }
  }

  Future<void> retryPayment(String billId) async {
    _setDetail(billId, const BillDetailState());
    await ensurePayment(billId);
  }

  void _setDetail(String billId, BillDetailState detail) {
    state = state.copyWith(
      details: <String, BillDetailState>{...state.details, billId: detail},
    );
  }

  static List<BillRecord> _merge(
    List<BillRecord> current,
    List<BillRecord> incoming,
  ) {
    final seen = <String>{};
    final out = <BillRecord>[];
    for (final bill in [...current, ...incoming]) {
      if (bill.id.isEmpty || !seen.add(bill.id)) continue;
      out.add(bill);
    }
    return out;
  }
}
