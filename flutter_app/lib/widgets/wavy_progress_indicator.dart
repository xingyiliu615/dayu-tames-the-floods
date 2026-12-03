// F4：M3 Expressive 风格的波浪进度指示器（确定 / 不确定）。
//
// 为什么自写：Flutter SDK（material_ui 1.12.0）目前没有波浪进度/Expressive
// loading 指示器（flutter/flutter#184945 仍在跟踪），pub 上的候选包都是单人维护、
// 月下载 <1.3k 的新包（28MB 的候选包还被体积规则排除）；自写 200 行的 painter
// 反而更小、更可控。评估与链接见 docs/PROGRESS.md F4 第 1 节。
//
// 省电（AGENTS §F）：只在「系统允许动画 + TickerMode 开启 + 所在路由可见 +
// 应用在前台」时运行；其余情况退化为静态波形（不确定模式停在 35% 处）。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:water_widget/theme/motion.dart';

class WavyProgressIndicator extends StatefulWidget {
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

  /// 控件总高度（波形上下振幅 + 线宽都在这之内）。
  final double height;

  /// 活动波形颜色；默认 `colorScheme.primary`。
  final Color? color;

  /// 轨道颜色；默认 `colorScheme.surfaceContainerHighest`。
  final Color? trackColor;

  final String? semanticsLabel;

  /// 语义值：确定模式默认「n%」，不确定模式由调用方给「进行中」等文案。
  final String? semanticsValue;

  /// 一个完整波形的长度（dp）。
  final double wavelength;

  /// 末端停止点（M3E 进度指示器在轨道末端有一个小圆点）。
  final bool showStopIndicator;

  @override
  State<WavyProgressIndicator> createState() => _WavyProgressIndicatorState();
}

class _WavyProgressIndicatorState extends State<WavyProgressIndicator>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;

  /// 当前是否允许播放动画（系统动画 + TickerMode + 路由可见 + 前台）。
  ///
  /// 初值 false：第一帧在 build 里判定后由 post-frame 回调启动 Ticker，
  /// 避免在 build 期间改动画状态。
  bool _animate = false;
  bool _resumed = true;

  bool get _indeterminate => widget.value == null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = AnimationController(vsync: this, duration: AppMotion.wave);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    if (mounted) setState(() {});
  }

  /// 只在不确定模式、系统允许动画、TickerMode 开启、路由可见、应用在前台时播放。
  ///
  /// 这些取值都在 [build] 里读取，以便注册对 MediaQuery / TickerMode /
  /// ModalRoute 的依赖；控制器本身在帧后启动/停止，避免在 build 中改动画状态。
  bool _shouldAnimate(BuildContext context) {
    if (!_indeterminate) return false;
    final route = ModalRoute.of(context);
    return AppMotion.enabled(context) && (route?.isCurrent ?? true) && _resumed;
  }

  void _applyMotion() {
    if (!mounted) return;
    if (_animate) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final animate = _shouldAnimate(context);
    if (animate != _animate || (animate && !_controller.isAnimating)) {
      _animate = animate;
      WidgetsBinding.instance.addPostFrameCallback((_) => _applyMotion());
    }
    final scheme = Theme.of(context).colorScheme;
    final color = widget.color ?? scheme.primary;
    final trackColor = widget.trackColor ?? scheme.surfaceContainerHighest;
    final value = widget.value?.clamp(0.0, 1.0);
    final semanticsValue =
        widget.semanticsValue ??
        (value == null ? null : '${(value * 100).round()}%');

    return Semantics(
      container: true,
      label: widget.semanticsLabel,
      value: semanticsValue,
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => CustomPaint(
              size: Size(double.infinity, widget.height),
              painter: _WavyProgressPainter(
                value: value,
                // 停止时固定在 35% 处，静帧仍是「进行中」的视觉。
                phase: _animate ? _controller.value : 0.35,
                color: color,
                trackColor: trackColor,
                wavelength: math.max(8, widget.wavelength),
                showStopIndicator: widget.showStopIndicator,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WavyProgressPainter extends CustomPainter {
  const _WavyProgressPainter({
    required this.value,
    required this.phase,
    required this.color,
    required this.trackColor,
    required this.wavelength,
    required this.showStopIndicator,
  });

  final double? value;
  final double phase;
  final Color color;
  final Color trackColor;
  final double wavelength;
  final bool showStopIndicator;

  static const double _strokeWidth = 2.5;
  static const double _indeterminateSegment = 0.32;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final midY = size.height / 2;
    final amplitude = math.max(0.0, (size.height - _strokeWidth) / 2);
    final stopSize = showStopIndicator ? _strokeWidth * 2.4 : 0.0;
    final trackEnd = math.max(_strokeWidth, size.width - stopSize);

    final trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = _strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(_strokeWidth / 2, midY),
      Offset(trackEnd, midY),
      trackPaint,
    );
    if (showStopIndicator) {
      canvas.drawCircle(
        Offset(size.width - _strokeWidth, midY),
        _strokeWidth,
        Paint()..color = trackColor,
      );
    }

    final wavePaint = Paint()
      ..color = color
      ..strokeWidth = _strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final determinate = value;
    if (determinate != null) {
      final end = trackEnd * determinate;
      if (end > _strokeWidth) {
        _drawWave(
          canvas,
          wavePaint,
          startX: _strokeWidth / 2,
          endX: end,
          midY: midY,
          amplitude: amplitude,
          phase: 0,
        );
      }
      return;
    }

    // 不确定：一段 32% 宽度的波形来回穿过轨道；停止时固定在 35% 处。
    final segment = trackEnd * _indeterminateSegment;
    final travel = trackEnd + segment;
    final t = phase;
    final startX = -segment + travel * t;
    final endX = startX + segment;
    final visibleStart = math.max(_strokeWidth / 2, startX);
    final visibleEnd = math.min(trackEnd, endX);
    if (visibleEnd <= visibleStart) return;
    _drawWave(
      canvas,
      wavePaint,
      startX: visibleStart,
      endX: visibleEnd,
      midY: midY,
      amplitude: amplitude,
      phase: 2 * math.pi * t * 2,
    );
  }

  void _drawWave(
    Canvas canvas,
    Paint paint, {
    required double startX,
    required double endX,
    required double midY,
    required double amplitude,
    required double phase,
  }) {
    final steps = math.max(6, ((endX - startX) / 2).ceil());
    final path = Path();
    for (var i = 0; i <= steps; i++) {
      final x = startX + (endX - startX) * i / steps;
      // 两端把振幅收到 0，圆头端点不会出现「断崖」。
      final edge = math.min(x - startX, endX - x);
      final taper = (edge / (wavelength / 3)).clamp(0.0, 1.0);
      final y =
          midY +
          amplitude * taper * math.sin(2 * math.pi * x / wavelength - phase);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_WavyProgressPainter old) =>
      old.value != value ||
      old.phase != phase ||
      old.color != color ||
      old.trackColor != trackColor ||
      old.wavelength != wavelength ||
      old.showStopIndicator != showStopIndicator;
}
