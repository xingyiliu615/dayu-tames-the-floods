// 额度详情·钱包段视图状态与充值状态机。
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/data/app_error.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';

enum WalletStatus { loading, error, empty, data }

/// 充值流程阶段：原生一次调用内含「建单 → 支付宝 → 订单核对」，
/// Dart 只能观察到「准备中」与最终结果，因此中间阶段合并为 [preparing]。
enum RechargeStage {
  idle,
  preparing,
  checking,
  success,
  cancelled,
  failed,
  pendingCheck,
}

@immutable
class WalletActionResult {
  const WalletActionResult({this.message = '', this.isError = false});

  final String message;
  final bool isError;
}

@immutable
class WalletState {
  const WalletState({
    this.status = WalletStatus.loading,
    this.missingAppToken = false,
    this.currentAccountId = '',
    this.wallets = const <WalletInfo>[],
    this.selectedWallet,
    this.products = const <RechargeProductInfo>[],
    this.selectedProductId = '',
    this.productsLoading = false,
    this.productsError = '',
    this.error,
    this.notice = '',
    this.exchange,
    this.exchangeLoading = false,
    this.exchangeError = '',
    this.exchanging = false,
    this.exchangeMessage = '',
    this.rechargeStage = RechargeStage.idle,
    this.rechargeMessage = '',
    this.rechargeIsError = false,
    this.pendingOrderId = '',
  });

  final WalletStatus status;
  final bool missingAppToken;
  final String currentAccountId;
  final List<WalletInfo> wallets;
  final WalletInfo? selectedWallet;
  final List<RechargeProductInfo> products;
  final String selectedProductId;
  final bool productsLoading;
  final String productsError;
  final AppError? error;
  final String notice;

  final ExchangeOptions? exchange;
  final bool exchangeLoading;
  final String exchangeError;
  final bool exchanging;
  final String exchangeMessage;

  final RechargeStage rechargeStage;
  final String rechargeMessage;
  final bool rechargeIsError;

  /// 已创建但尚未核对完成的充值订单（用于「查询本次充值结果」）。
  final String pendingOrderId;

  bool get hasData => wallets.isNotEmpty;
  bool get hasPendingOrder => pendingOrderId.isNotEmpty;
  bool get busy =>
      productsLoading ||
      exchanging ||
      rechargeStage == RechargeStage.preparing ||
      rechargeStage == RechargeStage.checking;
  bool get canRecharge =>
      selectedWallet != null &&
      selectedProductId.isNotEmpty &&
      pendingOrderId.isEmpty &&
      !busy;

  RechargeProductInfo? get selectedProduct {
    for (final product in products) {
      if (product.id == selectedProductId) return product;
    }
    return null;
  }

  WalletState copyWith({
    WalletStatus? status,
    bool? missingAppToken,
    String? currentAccountId,
    List<WalletInfo>? wallets,
    WalletInfo? selectedWallet,
    bool clearSelectedWallet = false,
    List<RechargeProductInfo>? products,
    String? selectedProductId,
    bool? productsLoading,
    String? productsError,
    AppError? error,
    bool clearError = false,
    String? notice,
    ExchangeOptions? exchange,
    bool clearExchange = false,
    bool? exchangeLoading,
    String? exchangeError,
    bool? exchanging,
    String? exchangeMessage,
    RechargeStage? rechargeStage,
    String? rechargeMessage,
    bool? rechargeIsError,
    String? pendingOrderId,
  }) {
    return WalletState(
      status: status ?? this.status,
      missingAppToken: missingAppToken ?? this.missingAppToken,
      currentAccountId: currentAccountId ?? this.currentAccountId,
      wallets: wallets ?? this.wallets,
      selectedWallet: clearSelectedWallet
          ? null
          : (selectedWallet ?? this.selectedWallet),
      products: products ?? this.products,
      selectedProductId: selectedProductId ?? this.selectedProductId,
      productsLoading: productsLoading ?? this.productsLoading,
      productsError: productsError ?? this.productsError,
      error: clearError ? null : (error ?? this.error),
      notice: notice ?? this.notice,
      exchange: clearExchange ? null : (exchange ?? this.exchange),
      exchangeLoading: exchangeLoading ?? this.exchangeLoading,
      exchangeError: exchangeError ?? this.exchangeError,
      exchanging: exchanging ?? this.exchanging,
      exchangeMessage: exchangeMessage ?? this.exchangeMessage,
      rechargeStage: rechargeStage ?? this.rechargeStage,
      rechargeMessage: rechargeMessage ?? this.rechargeMessage,
      rechargeIsError: rechargeIsError ?? this.rechargeIsError,
      pendingOrderId: pendingOrderId ?? this.pendingOrderId,
    );
  }
}
