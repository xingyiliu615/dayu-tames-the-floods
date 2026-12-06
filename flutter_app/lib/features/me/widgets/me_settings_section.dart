// 我的页设置分组：外观 / 水量显示与兑换比例 / 应用更新 / 关于。
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/app/feature_flags.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/l10n/strings_me.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';
import 'package:dayu_zhishui/widgets/widgets.dart';

class MeSettingsSection extends StatelessWidget {
  const MeSettingsSection({
    super.key,
    required this.waterUsage,
    required this.autoTask,
    required this.updateSubtitle,
    required this.onAppearance,
    required this.onWater,
    required this.onAutoTask,
    required this.onUpdate,
    required this.onNotification,
    required this.onAbout,
  });

  final WaterUsageSettingsData? waterUsage;
  final AutoTaskSettingsData? autoTask;
  final String updateSubtitle;
  final VoidCallback onAppearance;
  final VoidCallback onWater;
  final VoidCallback onAutoTask;
  final VoidCallback onUpdate;
  final VoidCallback onNotification;
  final VoidCallback onAbout;

  @override
  Widget build(BuildContext context) {
    final width = AppSpacing.widthOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          title: MeStrings.settingsSection,
          padding: EdgeInsets.fromLTRB(
            width,
            AppSpacing.xxl,
            width,
            AppSpacing.sm,
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: width),
          child: ListItemGroup(
            semanticLabel: MeStrings.settingsSection,
            children: [
              ListItem(
                title: MeStrings.settingsAppearance,
                subtitle: MeStrings.settingsAppearanceSubtitle,
                leading: const Icon(Icons.palette_outlined),
                showChevron: true,
                onTap: onAppearance,
              ),
              ListItem(
                title: MeStrings.settingsWater,
                subtitle: _waterSubtitle(waterUsage),
                leading: const Icon(Icons.water_drop_outlined),
                showChevron: true,
                onTap: onWater,
              ),
              ListItem(
                title: MeStrings.autoTaskTitle,
                subtitle: _autoTaskSubtitle(autoTask),
                leading: const Icon(Icons.schedule_outlined),
                showChevron: true,
                onTap: onAutoTask,
              ),
              // R1：F9 前隐藏更新入口（见 app/feature_flags.dart）。
              if (kAppUpdateCheckEnabled)
                ListItem(
                  title: MeStrings.settingsUpdate,
                  subtitle: updateSubtitle,
                  leading: const Icon(Icons.system_update_outlined),
                  showChevron: true,
                  onTap: onUpdate,
                ),
              ListItem(
                title: MeStrings.settingsNotification,
                subtitle: MeStrings.settingsNotificationSubtitle,
                leading: const Icon(Icons.notifications_active_outlined),
                showChevron: true,
                onTap: onNotification,
              ),
              ListItem(
                title: MeStrings.settingsAbout,
                subtitle: MeStrings.settingsAboutSubtitle,
                leading: const Icon(Icons.info_outline),
                showChevron: true,
                onTap: onAbout,
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String? _waterSubtitle(WaterUsageSettingsData? data) {
    if (data == null) return null;
    if (!data.visible) return MeStrings.settingsWaterHidden;
    return MeStrings.waterSummary(data.amountYuan, data.volumeMl);
  }

  /// 与旧版 AutoTaskSettings 的副标题一致：已关闭 / 待授权 / 每天 HH:mm。
  static String? _autoTaskSubtitle(AutoTaskSettingsData? data) {
    if (data == null) return MeStrings.autoTaskSectionSubtitle;
    if (!data.enabled) return MeStrings.autoTaskOff;
    if (!data.canScheduleExactAlarms) return MeStrings.autoTaskPendingAuth;
    return MeStrings.autoTaskEveryDay(
      MeStrings.autoTaskTimeOf(data.hour, data.minute),
    );
  }
}
