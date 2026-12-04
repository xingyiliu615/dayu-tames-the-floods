// 登录状态展示映射（F1：每个账号只有一个登录状态，不再区分用水/积分通道）。
//
// 状态原文来自 Kotlin（`LoginStatusStore` + `TokenValidity.label`，属 CORE，不可改），
// 这里只把五种原始文案映射为「有效 / 已失效 / 未登录」三种可操作语义，外加原生尚未
// 返回检查结果时的中性「未检测」（首次进入账号页到自动检查完成之间的短暂状态）。
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/l10n/strings_me.dart';
import 'package:dayu_zhishui/widgets/status_chip.dart';

enum AccountLoginState {
  /// 已有登录凭据且校验通过。
  valid,

  /// 已有登录凭据但服务端明确判定失效（`-99`），需要重新登录。
  expired,

  /// 没有任何登录凭据。
  notLoggedIn,

  /// 有凭据但还没有检查结果（原生 `TokenValidity.UNCHECKED` / `CHECKING`）。
  unchecked,

  /// 检查请求本身失败（超时/网络/未知响应），不代表凭据失效。
  checkFailed,
}

/// 由 `hasAppToken` + 原生状态文案推导唯一登录状态。
AccountLoginState accountLoginState(AccountSummary account) {
  if (!account.hasAppToken) return AccountLoginState.notLoggedIn;
  final status = account.appLoginStatus;
  if (status.contains('有效')) return AccountLoginState.valid;
  // 只有服务端明确要求重新验证才算「已失效」；「检测失败」是请求失败，单独展示。
  if (status.contains('需重新')) return AccountLoginState.expired;
  if (status.contains('失败')) return AccountLoginState.checkFailed;
  return AccountLoginState.unchecked;
}

String accountLoginLabel(AccountLoginState state) => switch (state) {
  AccountLoginState.valid => MeStrings.accountLoginValid,
  AccountLoginState.expired => MeStrings.accountLoginExpired,
  AccountLoginState.notLoggedIn => MeStrings.accountLoginNone,
  AccountLoginState.unchecked => MeStrings.accountLoginUnchecked,
  AccountLoginState.checkFailed => MeStrings.accountLoginCheckFailed,
};

StatusTone accountLoginTone(AccountLoginState state) => switch (state) {
  AccountLoginState.valid => StatusTone.success,
  AccountLoginState.expired => StatusTone.warning,
  AccountLoginState.notLoggedIn => StatusTone.neutral,
  AccountLoginState.unchecked => StatusTone.primary,
  AccountLoginState.checkFailed => StatusTone.warning,
};
