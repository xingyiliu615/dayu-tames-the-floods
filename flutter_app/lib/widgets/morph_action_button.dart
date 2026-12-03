// F4：设备「启动 / 停止」的形变按钮。
//
// - 胶囊（1000dp 连续圆角）↔ 运行中形状（16dp 连续圆角，M3 Expressive 中等
//   按钮选中态的形状值，见 SDK `material_ui` 的 elevated_button_defaults_m3e）。
// - 显式动画 300ms、M3 emphasized 曲线；系统「移除动画」时为 0ms。
// - 尺寸稳定：所有状态的可见文案都是两个汉字，按钮最小尺寸固定 104×48，
//   形变不会改变按钮宽度，也不会挤动同一行的其它控件（AGENTS §G）。
// - 动画期间不禁用点击；是否可点只由 [onPressed] 决定（防重复点击仍由调用方
//   的 pending 状态控制）。
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import 'package:water_widget/theme/app_tokens.dart';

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

  /// true：运行中形态（更小圆角）；false：胶囊形态。
  final bool morphed;

  final String idleLabel;
  final String morphedLabel;
  final IconData idleIcon;
  final IconData morphedIcon;

  /// null 表示不可点（请求进行中 / 未登录）。
  final VoidCallback? onPressed;

  /// 请求进行中：图标位置换成同尺寸的加载圈，可见文案保持两个汉字。
  final bool busy;

  /// 进行中的无障碍标签（可见文案不变成三字，避免宽度变化挤动布局）。
  final String? busyLabel;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.resolve(context, AppMotion.morph);
    final label = morphed ? morphedLabel : idleLabel;

    return Semantics(
      container: true,
      button: true,
      enabled: onPressed != null,
      label: busy ? (busyLabel ?? label) : label,
      onTap: onPressed,
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          // 初值 = 终值：首次构建不播放动画；之后按目标值从当前形状平滑过渡。
          tween: Tween<double>(begin: morphed ? 1 : 0, end: morphed ? 1 : 0),
          duration: duration,
          curve: AppMotion.emphasized,
          builder: (context, t, _) {
            final radius = lerpDouble(AppCorner.full, AppCorner.md, t)!;
            return FilledButton(
              onPressed: onPressed,
              style: FilledButton.styleFrom(
                minimumSize: const Size(104, AppSpacing.minTouchTarget),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                shape: RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.circular(radius),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: AppSizes.icon,
                    height: AppSizes.icon,
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: AppMotion.resolve(context, AppMotion.mid),
                        switchInCurve: AppMotion.emphasized,
                        switchOutCurve: AppMotion.emphasizedAccelerate,
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: ScaleTransition(
                            scale: Tween<double>(
                              begin: 0.9,
                              end: 1,
                            ).animate(animation),
                            child: child,
                          ),
                        ),
                        child: busy
                            ? const SizedBox(
                                key: ValueKey<String>('busy'),
                                width: AppSizes.iconSm,
                                height: AppSizes.iconSm,
                                child: CircularProgressIndicator(
                                  strokeWidth: AppSizes.progressStroke,
                                ),
                              )
                            : Icon(
                                morphed ? morphedIcon : idleIcon,
                                key: ValueKey<bool>(morphed),
                                size: AppSizes.icon,
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  // 文案与图标同步过渡：两字标签长度一致，宽度不会跳动。
                  AnimatedSwitcher(
                    duration: AppMotion.resolve(context, AppMotion.mid),
                    switchInCurve: AppMotion.emphasized,
                    switchOutCurve: AppMotion.emphasizedAccelerate,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: Tween<double>(
                          begin: 0.9,
                          end: 1,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: Text(label, key: ValueKey<String>(label)),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
