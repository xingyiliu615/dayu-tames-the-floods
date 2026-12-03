// 登录状态展示映射（F1：每个账号只有一个登录状态，不再区分用水/积分通道）。
//
// 状态原文来自 Kotlin（`LoginStatusStore` + `TokenValidity.label`，属 CORE，不可改），
// 这里只把五种原始文案映射为「有效 / 已失效 / 未登录」三种可操作语义，外加原生尚未
// 返回检查结果时的中性「未检测」（首次进入账号页到自动检查完成之间的短暂状态）。
import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/l10n/strings_me.dart';
import 'package:water_widget/widgets/status_chip.dart';

enum AccountLoginState {
  /// 已有登录凭据且校验通过。
  valid,

  /// 已有登录凭据但校验失败/已过期，需要重新登录。
  expired,

  /// 没有任何登录凭据。
  notLoggedIn,

  /// 有凭据但还没有检查结果（原生 `TokenValidity.UNCHECKED` / `CHECKING`）。
  unchecked,
}

/// 由 `hasAppToken` + 原生状态文案推导唯一登录状态。
AccountLoginState accountLoginState(AccountSummary account) {
  if (!account.hasAppToken) return AccountLoginState.notLoggedIn;
  final status = account.appLoginStatus;
  if (status.contains('有效')) return AccountLoginState.valid;
  if (status.contains('需重新') || status.contains('失败')) {
    return AccountLoginState.expired;
  }
  return AccountLoginState.unchecked;
}

String accountLoginLabel(AccountLoginState state) => switch (state) {
      AccountLoginState.valid => MeStrings.accountLoginValid,
      AccountLoginState.expired => MeStrings.accountLoginExpired,
      AccountLoginState.notLoggedIn => MeStrings.accountLoginNone,
      AccountLoginState.unchecked => MeStrings.accountLoginUnchecked,
    };

StatusTone accountLoginTone(AccountLoginState state) => switch (state) {
      AccountLoginState.valid => StatusTone.success,
      AccountLoginState.expired => StatusTone.warning,
      AccountLoginState.notLoggedIn => StatusTone.neutral,
      AccountLoginState.unchecked => StatusTone.primary,
    };
