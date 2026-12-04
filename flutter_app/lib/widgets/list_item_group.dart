// 列表分组：官方 Material 3 `Card` 承载一组 `ListTile`，组内用官方 `Divider`。
//
// F4.5：去掉自绘连续圆角容器，形状/底色/裁剪由 `Card` 默认值提供。
import 'package:material_ui/material_ui.dart';

class ListItemGroup extends StatelessWidget {
  const ListItemGroup({
    super.key,
    required this.children,
    this.semanticLabel,
    this.padding = EdgeInsets.zero,
  });

  final List<Widget> children;
  final String? semanticLabel;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final separated = <Widget>[];
    for (var index = 0; index < children.length; index++) {
      separated.add(children[index]);
      if (index != children.length - 1) {
        separated.add(const Divider(height: 1));
      }
    }

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: Padding(
        padding: padding,
        child: Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          clipBehavior: Clip.antiAlias,
          child: Column(mainAxisSize: MainAxisSize.min, children: separated),
        ),
      ),
    );
  }
}
