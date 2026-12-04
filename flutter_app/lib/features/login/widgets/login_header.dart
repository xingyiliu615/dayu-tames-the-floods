// 登录页头部：说明、重新登录提示、下一步提示与隐私说明。
//
// 没有通道选择控件；页面模式由入参决定：app=用水登录，alipay=积分验证（1,5 通道）。
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/features/login/login_state.dart';
import 'package:dayu_zhishui/l10n/strings_login.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';
import 'package:dayu_zhishui/widgets/widgets.dart';

class LoginHeader extends StatelessWidget {
  const LoginHeader({
    super.key,
    required this.state,
    required this.maskedPhone,
  });

  final LoginState state;
  final String maskedPhone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final verifyPoints = state.platform == LoginPlatformEnum.alipay;
    return CommonCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            verifyPoints ? LoginStrings.verifySubtitle : LoginStrings.subtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (maskedPhone.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              verifyPoints
                  ? LoginStrings.verifyReloginHint(maskedPhone)
                  : LoginStrings.reloginHint(maskedPhone),
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline,
                size: AppSizes.icon,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  state.nextHint,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            LoginStrings.privacyNote,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
