// 额度详情·钱包段 view-model：钱包/产品/充值订单/兑换。
//
// 充值、支付、订单核对与金额换算全部在原生 Kotlin（WalletApiImpl / WalletActivity 逻辑）；
// 本类只维护界面阶段、待核对订单的本地记录与展示文案。
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:water_widget/data/account_revision.dart';
import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/data/pending_recharge_store.dart';
import 'package:water_widget/data/providers.dart';
import 'package:water_widget/data/result.dart';
import 'package:water_widget/features/quota/wallet_state.dart';
import 'package:water_widget/l10n/strings_quota.dart';

final walletControllerProvider =
    NotifierProvider.autoDispose<WalletController, WalletState>(
      WalletController.new,
    );

class WalletController extends Notifier<WalletState> {
  Future<void>? _inFlight;
  bool _started = false;

  @override
  WalletState build() {
    ref.listen<int>(accountRevisionProvider, (previous, next) {
      if (next != previous) unawaited(load());
    });
    return const WalletState();
  }

  void ensureLoaded() {
    if (_started) return;
    _started = true;
    scheduleMicrotask(() => unawaited(load()));
  }

  Future<void> load() {
    final running = _inFlight;
    if (running != null) return running;
    final future = _load().whenComplete(() => _inFlight = null);
    _inFlight = future;
    return future;
  }

  Future<void> refresh() => load();

  Future<void> _load() async {
    state = state.copyWith(
      status: WalletStatus.loading,
      notice: '',
      productsError: '',
      exchangeError: '',
      clearExchange: true,
      pendingOrderId: '',
      rechargeStage: RechargeStage.idle,
      rechargeMessage: '',
      rechargeIsError: false,
      clearError: true,
    );
    final accountsResult = await ref
        .read(accountRepositoryProvider)
        .listAccounts();
    if (!ref.mounted) return;
    final accounts = accountsResult.valueOrNull;
    if (accounts == null) {
      state = state.copyWith(
        status: WalletStatus.error,
        error: accountsResult.errorOrNull,
      );
      return;
    }
    AccountSummary? current;
    for (final account in accounts) {
      if (account.isCurrent) {
        current = account;
        break;
      }
    }
    if (current == null || !current.hasAppToken) {
      state = state.copyWith(
        status: WalletStatus.empty,
        missingAppToken: true,
        currentAccountId: current?.accountId ?? '',
        wallets: const <WalletInfo>[],
        clearSelectedWallet: true,
        products: const <RechargeProductInfo>[],
        selectedProductId: '',
        clearExchange: true,
        pendingOrderId: '',
      );
      return;
    }
    state = state.copyWith(
      currentAccountId: current.accountId,
      missingAppToken: false,
    );
    // 待核对订单的本地读取不阻塞钱包加载（插件不可用时也不会卡住页面）。
    unawaited(_restorePending(current.accountId));
    final walletsFuture = ref.read(walletRepositoryProvider).loadWallets();
    final exchangeFuture = ref
        .read(walletRepositoryProvider)
        .loadExchangeOptions();
    final walletsResult = await walletsFuture;
    final exchangeResult = await exchangeFuture;
    if (!ref.mounted) return;
    final exchange = exchangeResult.valueOrNull;
    state = state.copyWith(
      currentAccountId: current.accountId,
      missingAppToken: false,
      exchange: exchange,
      exchangeLoading: false,
      exchangeError: exchangeResult.errorOrNull?.message ?? '',
    );
    final wallets = walletsResult.valueOrNull;
    if (wallets == null) {
      state = state.copyWith(
        status: WalletStatus.error,
        error: walletsResult.errorOrNull,
      );
      return;
    }
    if (wallets.isEmpty) {
      state = state.copyWith(
        status: WalletStatus.empty,
        wallets: const <WalletInfo>[],
        clearSelectedWallet: true,
        products: const <RechargeProductInfo>[],
        selectedProductId: '',
      );
      return;
    }
    final previous = state.selectedWallet;
    WalletInfo selected = wallets.first;
    for (final wallet in wallets) {
      if (previous != null &&
          wallet.endpointId == previous.endpointId &&
          wallet.ownerId == previous.ownerId) {
        selected = wallet;
        break;
      }
    }
    state = state.copyWith(
      status: WalletStatus.data,
      wallets: wallets,
      selectedWallet: selected,
      products: const <RechargeProductInfo>[],
      selectedProductId: '',
    );
    await _loadProducts(selected);
  }

  Future<void> _restorePending(String accountId) async {
    final pending = await ref
        .read(pendingRechargeStoreProvider)
        .read(accountId);
    if (!ref.mounted || pending == null || pending.isEmpty) return;
    if (state.currentAccountId != accountId) return;
    state = state.copyWith(pendingOrderId: pending);
  }

  Future<void> selectWallet(WalletInfo wallet) async {
    final current = state.selectedWallet;
    if (current != null &&
        current.endpointId == wallet.endpointId &&
        current.ownerId == wallet.ownerId &&
        state.products.isNotEmpty) {
      return;
    }
    state = state.copyWith(
      selectedWallet: wallet,
      products: const <RechargeProductInfo>[],
      selectedProductId: '',
      productsError: '',
      notice: '',
      clearError: true,
    );
    await _loadProducts(wallet);
  }

  Future<void> _loadProducts(WalletInfo wallet) async {
    state = state.copyWith(productsLoading: true, productsError: '');
    final result = await ref
        .read(walletRepositoryProvider)
        .loadRechargeProducts(wallet.endpointId);
    if (!ref.mounted) return;
    final products = result.valueOrNull;
    if (products == null) {
      state = state.copyWith(
        productsLoading: false,
        productsError:
            result.errorOrNull?.message ?? QuotaStrings.walletLoadFailed,
      );
      return;
    }
    String selected = state.selectedProductId;
    if (!products.any((product) => product.id == selected)) selected = '';
    state = state.copyWith(
      productsLoading: false,
      products: products,
      selectedProductId: selected,
    );
  }

  void selectProduct(String productId) {
    state = state.copyWith(selectedProductId: productId, notice: '');
  }

  Future<void> startRecharge(RechargeProductInfo product) async {
    final wallet = state.selectedWallet;
    if (wallet == null || state.busy || state.hasPendingOrder) return;
    state = state.copyWith(
      selectedProductId: product.id,
      rechargeStage: RechargeStage.preparing,
      rechargeMessage: QuotaStrings.rechargeOpening,
      rechargeIsError: false,
      notice: '',
      clearError: true,
    );
    final result = await ref
        .read(walletRepositoryProvider)
        .startRecharge(wallet.endpointId, wallet.ownerId, product.id);
    if (!ref.mounted) return;
    switch (result) {
      case Ok(:final value):
        await _applyAlipay(value);
      case Err(:final error):
        state = state.copyWith(
          rechargeStage: RechargeStage.failed,
          rechargeMessage: error.message,
          rechargeIsError: true,
        );
    }
  }

  Future<void> _applyAlipay(AlipayResultData value) async {
    switch (value.kind) {
      case AlipayResultKindEnum.success:
        await _clearPending();
        if (!ref.mounted) return;
        state = state.copyWith(
          rechargeStage: RechargeStage.success,
          rechargeMessage: value.message,
          rechargeIsError: false,
          notice: value.message,
        );
        await _reloadWallets(value.message);
      case AlipayResultKindEnum.cancelled:
        await _clearPending();
        if (!ref.mounted) return;
        state = state.copyWith(
          rechargeStage: RechargeStage.cancelled,
          rechargeMessage: value.message,
          rechargeIsError: false,
        );
      case AlipayResultKindEnum.failed:
        await _clearPending();
        if (!ref.mounted) return;
        state = state.copyWith(
          rechargeStage: RechargeStage.failed,
          rechargeMessage: value.message,
          rechargeIsError: true,
        );
      case AlipayResultKindEnum.processing:
        if (value.orderId.isNotEmpty) {
          await ref
              .read(pendingRechargeStoreProvider)
              .write(state.currentAccountId, value.orderId);
          if (!ref.mounted) return;
        }
        state = state.copyWith(
          rechargeStage: RechargeStage.pendingCheck,
          rechargeMessage: value.message,
          rechargeIsError: false,
          pendingOrderId: value.orderId.isNotEmpty
              ? value.orderId
              : state.pendingOrderId,
        );
    }
  }

  Future<void> checkPendingOrder() async {
    final orderId = state.pendingOrderId;
    if (orderId.isEmpty || state.busy) return;
    state = state.copyWith(
      rechargeStage: RechargeStage.checking,
      rechargeMessage: QuotaStrings.rechargeChecking,
      rechargeIsError: false,
    );
    final result = await ref
        .read(walletRepositoryProvider)
        .checkRecharge(orderId);
    if (!ref.mounted) return;
    switch (result) {
      case Ok(:final value):
        switch (value.status) {
          case RechargeStatusEnum.paid:
            await _clearPending();
            if (!ref.mounted) return;
            state = state.copyWith(
              rechargeStage: RechargeStage.success,
              rechargeMessage: value.message,
              rechargeIsError: false,
              notice: value.message,
            );
            await _reloadWallets(value.message);
          case RechargeStatusEnum.failed:
            await _clearPending();
            if (!ref.mounted) return;
            state = state.copyWith(
              rechargeStage: RechargeStage.failed,
              rechargeMessage: value.message,
              rechargeIsError: true,
            );
          case RechargeStatusEnum.cancelled:
            await _clearPending();
            if (!ref.mounted) return;
            state = state.copyWith(
              rechargeStage: RechargeStage.cancelled,
              rechargeMessage: value.message,
              rechargeIsError: false,
            );
          case RechargeStatusEnum.pending:
          case RechargeStatusEnum.unavailable:
            state = state.copyWith(
              rechargeStage: RechargeStage.pendingCheck,
              rechargeMessage: value.message,
              rechargeIsError: false,
            );
        }
      case Err(:final error):
        state = state.copyWith(
          rechargeStage: RechargeStage.pendingCheck,
          rechargeMessage: error.message,
          rechargeIsError: true,
        );
    }
  }

  Future<void> _reloadWallets(
    String notice, {
    bool reloadProducts = true,
  }) async {
    final result = await ref.read(walletRepositoryProvider).loadWallets();
    final exchange = await ref
        .read(walletRepositoryProvider)
        .loadExchangeOptions();
    if (!ref.mounted) return;
    final wallets = result.valueOrNull;
    if (wallets != null && wallets.isNotEmpty) {
      final previous = state.selectedWallet;
      WalletInfo selected = wallets.first;
      for (final wallet in wallets) {
        if (previous != null &&
            wallet.endpointId == previous.endpointId &&
            wallet.ownerId == previous.ownerId) {
          selected = wallet;
          break;
        }
      }
      state = state.copyWith(
        status: WalletStatus.data,
        wallets: wallets,
        selectedWallet: selected,
        notice: notice,
        exchange: exchange.valueOrNull,
        exchangeError: exchange.errorOrNull?.message ?? '',
      );
      if (reloadProducts) await _loadProducts(selected);
    } else {
      state = state.copyWith(notice: notice);
    }
  }

  Future<ExchangeQuote?> quote(int unitScore, int quantity) async {
    final available = state.exchange?.availableScore ?? 0;
    final result = await ref
        .read(walletRepositoryProvider)
        .exchangeQuote(unitScore, quantity, available);
    return result.valueOrNull;
  }

  Future<WalletActionResult> exchange({
    required int unitScore,
    required int quantity,
    required int totalScore,
  }) async {
    final wallet = state.selectedWallet;
    if (wallet == null) {
      return const WalletActionResult(
        message: QuotaStrings.exchangeNoWallet,
        isError: true,
      );
    }
    if (state.busy) return const WalletActionResult();
    state = state.copyWith(
      exchanging: true,
      exchangeMessage: QuotaStrings.exchangeInProgress,
      notice: '',
    );
    final result = await ref
        .read(walletRepositoryProvider)
        .exchangeScore(wallet.endpointId, totalScore);
    if (!ref.mounted) return const WalletActionResult();
    state = state.copyWith(exchanging: false);
    switch (result) {
      case Ok(:final value):
        state = state.copyWith(
          exchangeMessage: value.message,
          notice: value.message,
        );
        // 兑换只刷新余额与积分档位，不重载充值产品（沿用原 WalletActivity.refreshAfterExchange）。
        await _reloadWallets(value.message, reloadProducts: false);
        return WalletActionResult(message: value.message);
      case Err(:final error):
        state = state.copyWith(exchangeMessage: error.message);
        return WalletActionResult(message: error.message, isError: true);
    }
  }

  Future<void> _clearPending() async {
    final accountId = state.currentAccountId;
    if (accountId.isEmpty) return;
    await ref.read(pendingRechargeStoreProvider).clear(accountId);
    if (!ref.mounted) return;
    state = state.copyWith(pendingOrderId: '');
  }
}
