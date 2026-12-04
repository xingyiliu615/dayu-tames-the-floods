// 设备「启动 / 停止」按钮：官方 M3E 切换按钮。
//
// F4.5：删除自写 Tween 形变；形状形变由 `M3EButton` 的选中态提供（round↔square），
// 运行中在图标位嵌入 `M3ELoadingIndicator`。可见文案与最小尺寸保持原样，
// 防重复点击仍由调用方的 pending 状态控制（`onPressed` 为 null 即禁用）。
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class MorphActionButton extends StatelessWidget {
  const MorphActionButton({
    super.key,
    required this.morphed,
    required this.idleLabel,
    required this.morphedLabel,
    required this.idleIcon,
    required this.morphedIcon,
    required this.onPressed,
    this.busy = false,
    this.busyLabel,
  });

  /// true：运行中形态（由组件按选中态形变）。
  final bool morphed;

  final String idleLabel;
  final String morphedLabel;
  final IconData idleIcon;
  final IconData morphedIcon;

  /// null 表示不可点（请求进行中 / 未登录）。
  final VoidCallback? onPressed;

  /// 请求进行中：图标位置换成同尺寸的加载指示器。
  final bool busy;

  /// 进行中的无障碍标签。
  final String? busyLabel;

  @override
  Widget build(BuildContext context) {
    final label = morphed ? morphedLabel : idleLabel;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: busy ? (busyLabel ?? label) : label,
      child: M3EButton(
        onPressed: busy ? null : onPressed,
        label: Text(label),
        isSelected: morphed,
        icon: busy
            ? const SizedBox(
                width: 18,
                height: 18,
                child: M3ELoadingIndicator(indicatorSize: 18),
              )
            : Icon(morphed ? morphedIcon : idleIcon),
      ),
    );
  }
}
