// 我的页占位：会话 5 实现（账号管理、登录、设置）。debug 构建保留调试入口。
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/features/debug/debug_home.dart';
import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

class MePage extends StatelessWidget {
  const MePage({super.key});

  @override
  Widget build(BuildContext context) {
    final width = AppSpacing.widthOf(context);

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.navMe)),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.only(
            top: AppSpacing.huge,
            bottom: AppSpacing.xxl,
          ),
          children: [
            const EmptyState(
              icon: Icons.person_outline,
              title: AppStrings.mePlaceholderTitle,
              message: AppStrings.mePlaceholderMessage,
            ),
            if (kDebugMode) ...[
              SectionTitle(
                title: AppStrings.debugSection,
                padding: EdgeInsets.fromLTRB(
                  width,
                  AppSpacing.xxl,
                  width,
                  AppSpacing.sm,
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: width),
                child: CommonCard(
                  semanticLabel: AppStrings.openDebugTools,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const DebugHome(),
                    ),
                  ),
                  child: const InfoHeader(
                    title: AppStrings.openDebugTools,
                    icon: Icons.bug_report_outlined,
                    padding: EdgeInsets.zero,
                    trailing: Icon(Icons.chevron_right),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
