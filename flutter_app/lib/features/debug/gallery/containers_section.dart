// F4.5 验收页 · 容器与输入：卡片三变体、分段列表、Chip、Switch、文本框、菜单、底部弹窗。
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/features/debug/gallery/gallery_widgets.dart';
import 'package:water_widget/l10n/strings_gallery.dart';
import 'package:water_widget/theme/app_tokens.dart';

class ContainersSection extends StatefulWidget {
  const ContainersSection({super.key});

  @override
  State<ContainersSection> createState() => _ContainersSectionState();
}

class _ContainersSectionState extends State<ContainersSection> {
  bool _switchValue = true;
  final TextEditingController _alias = TextEditingController();

  @override
  void dispose() {
    _alias.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GallerySection(
      title: GalleryStrings.sectionContainers,
      source: GalleryStrings.sourceM3E,
      children: [
        GalleryDemo(
          label:
              '${GalleryStrings.cardElevated} / '
              '${GalleryStrings.cardFilled} / ${GalleryStrings.cardOutlined}',
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final variant in M3ECardVariant.values)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(
                        end: AppSpacing.sm,
                      ),
                      child: M3ECard(
                        variant: variant,
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Text(
                            GalleryStrings.cardBody,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        GalleryDemo(
          label: GalleryStrings.list,
          child: M3EList(
            itemCount: 2,
            itemBuilder: (context, index) => M3EListItem(
              headline: index == 0
                  ? GalleryStrings.listItemA
                  : GalleryStrings.listItemB,
              supportingText: GalleryStrings.listItemHint,
              leading: Icon(
                index == 0 ? Icons.shield_outlined : Icons.notifications_none,
              ),
              onTap: () {},
            ),
          ),
        ),
        GalleryDemo(
          label: GalleryStrings.chip,
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              M3EChip(
                label: GalleryStrings.chipAssist,
                leading: const Icon(Icons.auto_awesome_outlined),
                onPressed: () {},
              ),
              M3EChip(
                type: M3EChipType.filter,
                label: GalleryStrings.chipFilter,
                selected: true,
                onPressed: () {},
              ),
            ],
          ),
        ),
        GalleryDemo(
          label: '${GalleryStrings.switchLabel} · ${GalleryStrings.switchBody}',
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: M3ESwitch(
              value: _switchValue,
              onChanged: (value) => setState(() => _switchValue = value),
              semanticLabel: GalleryStrings.switchBody,
            ),
          ),
        ),
        GalleryDemo(
          label: GalleryStrings.textField,
          child: M3ETextField(
            label: GalleryStrings.textFieldLabel,
            controller: _alias,
            supportingText: GalleryStrings.listItemHint,
          ),
        ),
        GalleryDemo(
          label: GalleryStrings.menu,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: M3EMenu(
              anchorBuilder: (context, open) => M3EButton(
                onPressed: open,
                label: const Text(GalleryStrings.menuOpen),
                style: M3EButtonStyle.outlined,
              ),
              entries: [
                M3EMenuEntry(
                  label: GalleryStrings.menuDefault,
                  leading: const Icon(Icons.push_pin_outlined),
                  onPressed: () {},
                ),
                M3EMenuEntry(
                  label: GalleryStrings.menuDelete,
                  leading: const Icon(Icons.delete_outline),
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
        GalleryDemo(
          label: GalleryStrings.bottomSheet,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: M3EButton(
              onPressed: () => _openSheet(context),
              label: const Text(GalleryStrings.bottomSheetOpen),
              style: M3EButtonStyle.tonal,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openSheet(BuildContext context) {
    return M3EBottomSheet.show<void>(
      context,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Text(
          GalleryStrings.bottomSheetBody,
          style: Theme.of(sheetContext).textTheme.bodyMedium,
        ),
      ),
    );
  }
}
