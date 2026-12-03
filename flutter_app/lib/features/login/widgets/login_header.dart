// 登录页头部：说明、重新登录提示、下一步提示与隐私说明。
//
// F1：不再有「用水登录 / 积分登录」通道选择（源码两个旧入口行为完全相同）。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/features/login/login_state.dart';
import 'package:water_widget/l10n/strings_login.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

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
    return CommonCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            LoginStrings.subtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (maskedPhone.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              LoginStrings.reloginHint(maskedPhone),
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
