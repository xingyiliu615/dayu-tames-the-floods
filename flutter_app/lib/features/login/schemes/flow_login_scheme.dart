// 方案 A：分步卡片。顶部三段进度 + 单张主卡，与首页的卡片层级最一致。
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/features/login/login_scheme_view.dart';
import 'package:dayu_zhishui/features/login/widgets/login_step_head.dart';
import 'package:dayu_zhishui/l10n/strings_login.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';
import 'package:dayu_zhishui/widgets/widgets.dart';

class FlowLoginScheme extends StatelessWidget {
  const FlowLoginScheme({super.key, required this.data});

  final LoginSchemeData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.widthOf(context),
        AppSpacing.lg,
        AppSpacing.widthOf(context),
        AppSpacing.huge,
      ),
      children: [
        Text(
          LoginStrings.subtitle,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        LoginStepProgress(step: data.state.step),
        const SizedBox(height: AppSpacing.lg),
        CommonCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LoginStepHead(state: data.state, irregularIcon: true),
              const SizedBox(height: AppSpacing.lg),
              data.fields,
              if (data.error != null) ...[
                const SizedBox(height: AppSpacing.sm),
                data.error!,
              ],
              const SizedBox(height: AppSpacing.lg),
              data.actions,
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        const LoginPrivacyNote(),
      ],
    );
  }
}
