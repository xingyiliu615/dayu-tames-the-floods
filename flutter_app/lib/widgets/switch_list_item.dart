// 开关列表项：整行可点切换，Switch 自身保留语义。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/widgets/list_item.dart';

class SwitchListItem extends StatelessWidget {
  const SwitchListItem({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    final toggle = enabled ? () => onChanged!(!value) : null;
    return ListItem(
      title: title,
      subtitle: subtitle,
      leading: leading,
      semanticLabel: semanticLabel,
      onTap: toggle,
      trailing: Semantics(
        toggled: value,
        enabled: enabled,
        child: ExcludeSemantics(
          child: Switch(
            value: value,
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }
}
