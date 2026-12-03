// 波浪进度指示器：官方 M3 Expressive `M3EProgressIndicator.linearWavy`。
//
// F4.5：删除自绘 CustomPainter/Canvas/Path；确定/不确定两种模式由组件根据
// `value` 是否为空决定，颜色、振幅、波长都用组件默认值。
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class WavyProgressIndicator extends StatelessWidget {
  const WavyProgressIndicator({
    super.key,
    this.value,
    this.height = 8,
    this.color,
    this.trackColor,
    this.semanticsLabel,
    this.semanticsValue,
    this.wavelength = 40,
    this.showStopIndicator = true,
  });

  /// 0.0–1.0；为 null 时是不确定模式。
  final double? value;

  /// 控件总高度。
  final double height;

  final Color? color;
  final Color? trackColor;
  final String? semanticsLabel;
  final String? semanticsValue;

  /// 兼容旧 API：波长由组件默认值决定。
  final double wavelength;

  /// 兼容旧 API：末端停止点由组件默认值决定。
  final bool showStopIndicator;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Center(
        child: M3EProgressIndicator.linearWavy(
          value: value,
          color: color,
          trackColor: trackColor,
          showTrack: true,
          semanticsLabel: semanticsLabel,
          semanticsValue: semanticsValue,
        ),
      ),
    );
  }
}
