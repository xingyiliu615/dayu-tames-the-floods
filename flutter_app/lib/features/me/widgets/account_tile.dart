// 账号列表项：单选切换、唯一登录状态 Chip + 唯一「重新登录」、溢出菜单（检查状态/复制/删除）。
//
// F1：每个账号只显示一个登录状态（有效 / 已失效 / 未登录），只有一个重新登录入口；
// 历史 1,5 通道凭据由核心保留给任务使用，界面不再展示、也不单独复制。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/features/me/widgets/account_avatar.dart';
import 'package:water_widget/features/me/widgets/account_status.dart';
import 'package:water_widget/l10n/strings_me.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

enum AccountMenuAction { checkStatus, copyToken, delete }

class AccountTile extends StatelessWidget {
  const AccountTile({
    super.key,
    required this.account,
    required this.busy,
    required this.checking,
    required this.onSelect,
    required this.onRelogin,
    required this.onCheckStatus,
    required this.onCopy,
    required this.onDelete,
  });

  final AccountSummary account;
  final bool busy;
  final bool checking;
  final VoidCallback onSelect;

  final VoidCallback onRelogin;
  final VoidCallback onCheckStatus;
  final VoidCallback onCopy;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final selected = account.isCurrent;
    final loginState = accountLoginState(account);
    final loginLabel = accountLoginLabel(loginState);

    return CommonCard(
      selected: selected,
      showSelectedMark: false,
      enabled: !busy,
      onTap: selected || busy ? null : onSelect,
      semanticLabel: [
        account.title,
        account.maskedPhone,
        if (account.deviceSummary.isNotEmpty) account.deviceSummary,
        selected ? MeStrings.currentAccount : '',
        '${MeStrings.accountLoginStatus}，$loginLabel',
      ].where((part) => part.isNotEmpty).join('，'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: AppSpacing.giant,
                width: AppSizes.iconLg,
                child: Center(
                  child: Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    size: AppSizes.icon,
                    color: selected ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              AccountAvatar(label: account.title),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      account.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      account.maskedPhone,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    if (account.deviceSummary.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        account.deviceSummary,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (busy)
                const SizedBox(
                  width: AppSpacing.giant,
                  height: AppSpacing.giant,
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: CircularProgressIndicator(
                      strokeWidth: AppSizes.progressStroke,
                    ),
                  ),
                )
              else
                PopupMenuButton<AccountMenuAction>(
                  tooltip: MeStrings.accountMenu,
                  enabled: !busy,
                  onSelected: _handleMenu,
                  itemBuilder: (context) => _menuItems(context),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _LoginRow(
            state: loginState,
            label: loginLabel,
            busy: busy,
            onRelogin: onRelogin,
          ),
        ],
      ),
    );
  }

  List<PopupMenuEntry<AccountMenuAction>> _menuItems(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return [
      PopupMenuItem<AccountMenuAction>(
        value: AccountMenuAction.checkStatus,
        enabled: !checking,
        child: Text(MeStrings.accountCheckStatus),
      ),
      PopupMenuItem<AccountMenuAction>(
        value: AccountMenuAction.copyToken,
        enabled: account.hasAppToken,
        child: Text(MeStrings.accountCopyToken),
      ),
      PopupMenuItem<AccountMenuAction>(
        value: AccountMenuAction.delete,
        child: Text(
          MeStrings.accountDelete,
          style: TextStyle(color: scheme.error),
        ),
      ),
    ];
  }

  void _handleMenu(AccountMenuAction action) {
    switch (action) {
      case AccountMenuAction.checkStatus:
        onCheckStatus();
      case AccountMenuAction.copyToken:
        onCopy();
      case AccountMenuAction.delete:
        onDelete();
    }
  }
}

class _LoginRow extends StatelessWidget {
  const _LoginRow({
    required this.state,
    required this.label,
    required this.busy,
    required this.onRelogin,
  });

  final AccountLoginState state;
  final String label;
  final bool busy;
  final VoidCallback onRelogin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          MeStrings.accountLoginStatus,
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        StatusChip(
          label: label,
          tone: accountLoginTone(state),
          semanticLabel: '${MeStrings.accountLoginStatus}，$label',
        ),
        TextButton(
          onPressed: busy ? null : onRelogin,
          child: const Text(MeStrings.accountRelogin),
        ),
      ],
    );
  }
}
