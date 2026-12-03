// 首页消费统计：三张等宽等高指标卡 + 信息图标说明。
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/l10n/strings.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';
import 'package:dayu_zhishui/widgets/widgets.dart';

class HomeMetricsSection extends StatelessWidget {
  const HomeMetricsSection({
    super.key,
    required this.usage,
    required this.onOpenRecords,
  });

  final UsageSummary usage;
  final VoidCallback onOpenRecords;

  @override
  Widget build(BuildContext context) {
    final width = AppSpacing.widthOf(context);
    final metrics = <_MetricData>[
      _MetricData(
        label: AppStrings.statsToday,
        cost: usage.todayCostText,
        water: usage.todayWaterText,
      ),
      _MetricData(
        label: AppStrings.statsMonth,
        cost: usage.monthCostText,
        water: usage.monthWaterText,
      ),
      _MetricData(
        label: AppStrings.statsYear,
        cost: usage.yearCostText,
        water: usage.yearWaterText,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          title: AppStrings.statsSection,
          padding: EdgeInsets.fromLTRB(
            width,
            AppSpacing.xxl,
            width,
            AppSpacing.sm,
          ),
          trailing: IconButton(
            tooltip: AppStrings.statsInfoTitle,
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showInfo(context),
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: width),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var index = 0; index < metrics.length; index++) ...[
                  if (index > 0) const SizedBox(width: AppSpacing.md),
                  Expanded(child: _buildMetric(metrics[index])),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMetric(_MetricData metric) {
    return MetricCard(
      label: metric.label,
      value: metric.cost,
      symbol: '',
      secondary: metric.water,
      onTap: onOpenRecords,
      semanticLabel: [
        metric.label,
        metric.cost,
        metric.water,
        AppStrings.consumptionTitle,
      ].join('，'),
    );
  }

  void _showInfo(BuildContext context) {
    final lines = <String>[
      AppStrings.statsInfoEstimate,
      AppStrings.statsInfoPending,
      if (usage.syncNote.isNotEmpty)
        '${AppStrings.statsInfoSyncLabel}${usage.syncNote}',
      AppStrings.statsInfoOpenRecords,
    ];
    showCommonDialog(
      context,
      title: AppStrings.statsInfoTitle,
      message: lines.join('\n\n'),
      confirmText: AppStrings.close,
      showCancel: false,
    );
  }
}

class _MetricData {
  const _MetricData({
    required this.label,
    required this.cost,
    required this.water,
  });

  final String label;
  final String cost;
  final String water;
}
