// 我的页当前账号卡：首字母头像 + 脱敏手机号 + 用水/积分登录状态（只读，不提供切换）。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/features/me/widgets/account_avatar.dart';
import 'package:water_widget/features/me/widgets/account_status.dart';
import 'package:water_widget/l10n/strings_me.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

class CurrentAccountCard extends StatelessWidget {
  const CurrentAccountCard({super.key, required this.account});

  /// 当前账号；为空表示还没有可用于接水的账号。
  final AccountSummary? account;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final current = account;
    final title = current?.title ?? MeStrings.currentAccountNoLogin;
    final masked = current?.maskedPhone ?? '';

    return CommonCard(
      color: scheme.surfaceContainerHigh,
      semanticLabel: masked.isEmpty
          ? '${MeStrings.currentAccount}，$title'
          : '${MeStrings.currentAccount}，$title，$masked',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (current == null)
            const _AvatarPlaceholder()
          else
            AccountAvatar(label: title, size: AppSpacing.giant),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (masked.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    masked,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                if (current == null)
                  Text(
                    MeStrings.currentAccountNoLoginHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  )
                else
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      StatusChip(
                        label:
                            '${MeStrings.accountWaterLogin}：${current.appLoginStatus}',
                        tone: accountStatusTone(current.appLoginStatus),
                        semanticLabel:
                            '${MeStrings.accountWaterLogin}，${current.appLoginStatus}',
                      ),
                      StatusChip(
                        label:
                            '${MeStrings.accountPointsLogin}：${current.alipayLoginStatus}',
                        tone: accountStatusTone(current.alipayLoginStatus),
                        semanticLabel:
                            '${MeStrings.accountPointsLogin}，${current.alipayLoginStatus}',
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarPlaceholder extends StatelessWidget {
  const _AvatarPlaceholder();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        width: AppSpacing.giant,
        height: AppSpacing.giant,
        decoration: ShapeDecoration(
          color: scheme.surfaceContainerHighest,
          shape: const RoundedSuperellipseBorder(
            borderRadius: AppRadius.full,
          ),
        ),
        child: Icon(
          Icons.person_outline,
          size: AppSizes.iconLg,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
