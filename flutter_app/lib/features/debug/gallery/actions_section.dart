// F4.5 验收页 · 操作与按钮：切换按钮形状形变、连接式按钮组、分体按钮、FAB menu。
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/features/debug/gallery/gallery_widgets.dart';
import 'package:dayu_zhishui/l10n/strings_gallery.dart';

class ActionsSection extends StatefulWidget {
  const ActionsSection({super.key});

  @override
  State<ActionsSection> createState() => _ActionsSectionState();
}

class _ActionsSectionState extends State<ActionsSection> {
  bool _running = false;
  int _segment = 0;
  int _splitSelection = 0;

  @override
  Widget build(BuildContext context) {
    return GallerySection(
      title: GalleryStrings.sectionActions,
      source: GalleryStrings.sourceM3E,
      children: [
        GalleryDemo(
          label: GalleryStrings.toggleButton,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: M3EButton(
              onPressed: () => setState(() => _running = !_running),
              label: Text(
                _running ? GalleryStrings.stop : GalleryStrings.start,
              ),
              icon: Icon(
                _running ? Icons.stop_rounded : Icons.play_arrow_rounded,
              ),
              isSelected: _running,
            ),
          ),
        ),
        GalleryDemo(
          label: GalleryStrings.buttonGroup,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: M3EButtonGroup(
              type: M3EButtonGroupType.connected,
              selectedIndex: _segment,
              onSelectedIndexChanged: (index) =>
                  setState(() => _segment = index ?? 0),
              actions: const [
                M3EButtonGroupAction(label: Text(GalleryStrings.wallet)),
                M3EButtonGroupAction(label: Text(GalleryStrings.score)),
                M3EButtonGroupAction(label: Text(GalleryStrings.records)),
              ],
            ),
          ),
        ),
        GalleryDemo(
          label: GalleryStrings.splitButton,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: M3ESplitButton<int>(
              label: GalleryStrings.splitLabel,
              onPressed: () {},
              selectedValue: _splitSelection,
              onSelected: (value) => setState(() => _splitSelection = value),
              items: const [
                M3ESplitButtonItem<int>(
                  value: 0,
                  child: Text(GalleryStrings.splitOptionA),
                ),
                M3ESplitButtonItem<int>(
                  value: 1,
                  child: Text(GalleryStrings.splitOptionB),
                ),
              ],
            ),
          ),
        ),
        GalleryDemo(
          label: GalleryStrings.fabMenu,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: M3EFabMenu(
              items: [
                M3EFabMenuItem(
                  icon: const Icon(Icons.qr_code_scanner),
                  label: GalleryStrings.fabScan,
                  onPressed: () {},
                ),
                M3EFabMenuItem(
                  icon: const Icon(Icons.keyboard_alt_outlined),
                  label: GalleryStrings.fabManual,
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
