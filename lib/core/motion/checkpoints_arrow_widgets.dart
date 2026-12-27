import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'checkpoints_motion_painter.dart';

/// Animated Checkpoints horizontal progress bar whose leading tip carries
/// the signature emerald arrow nib and smoothly animates on every increment.
class CheckpointsArrowProgressBar extends StatelessWidget {
  const CheckpointsArrowProgressBar({
    super.key,
    required this.progress,
    required this.accentColor,
    this.height = 10,
    this.duration = const Duration(milliseconds: 520),
  });

  final double progress;
  final Color accentColor;
  final double height;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final trackColor = Theme.of(context).colorScheme.surfaceContainerHighest;
    final clamped = progress.clamp(0.0, 1.0);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: clamped),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, _) {
        return SizedBox(
          height: height + 6,
          width: double.infinity,
          child: CustomPaint(
            painter: _ArrowBarPainter(
              progress: animatedValue,
              accentColor: accentColor,
              trackColor: trackColor,
              barHeight: height,
            ),
          ),
        );
      },
    );
  }
}

class _ArrowBarPainter extends CustomPainter {
  const _ArrowBarPainter({
    required this.progress,
    required this.accentColor,
    required this.trackColor,
    required this.barHeight,
  });

  final double progress;
  final Color accentColor;
  final Color trackColor;
  final double barHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final radius = Radius.circular(barHeight / 2);

    // Background track
    final trackRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, cy - barHeight / 2, size.width, barHeight),
      radius,
    );
    canvas.drawRRect(trackRect, Paint()..color = trackColor);

    if (progress <= 0.005) return;

    final arrowLen = barHeight * 0.95;
    final fillRight = (size.width * progress).clamp(barHeight, size.width);
    final shaftRight = math.max(barHeight / 2, fillRight - arrowLen * 0.45);

    // Active ribbon shaft
    final shaftRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(0, cy - barHeight / 2, shaftRight, barHeight),
      topLeft: radius,
      bottomLeft: radius,
    );
    final fillPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          accentColor.withValues(alpha: 0.85),
          accentColor,
        ],
      ).createShader(Rect.fromLTWH(0, 0, fillRight, size.height));
    canvas.drawRRect(shaftRect, fillPaint);

    // Signature Checkpoints arrowhead nib riding the leading edge
    final headHalfH = barHeight * 0.82;
    final tipX = fillRight;
    final baseX = math.max(0.0, tipX - arrowLen);

    final arrowPath = Path()
      ..moveTo(tipX, cy)
      ..lineTo(baseX, cy - headHalfH)
      ..lineTo(baseX + arrowLen * 0.24, cy)
      ..lineTo(baseX, cy + headHalfH)
      ..close();

    canvas.drawPath(arrowPath, Paint()..color = accentColor);
  }

  @override
  bool shouldRepaint(covariant _ArrowBarPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.trackColor != trackColor;
  }
}

/// Animated orbital C-shaped progress ring echoing the Checkpoints logo:
/// a subtle center emerald dot, an animated arc, and a leading arrowhead
/// riding the progress tip.
class CheckpointsOrbitProgress extends StatelessWidget {
  const CheckpointsOrbitProgress({
    super.key,
    required this.progress,
    required this.accentColor,
    this.size = 76,
    this.centerLabel,
  });

  final double progress;
  final Color accentColor;
  final double size;
  final String? centerLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final clamped = progress.clamp(0.0, 1.0);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: clamped),
      duration: const Duration(milliseconds: 680),
      curve: const EaseInOutElasticCurve(split: 0.72, period: 0.55),
      builder: (context, animatedValue, _) {
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size.square(size),
                painter: _OrbitProgressPainter(
                  progress: animatedValue.clamp(0.0, 1.05),
                  accentColor: accentColor,
                  trackColor: colors.surfaceContainerHighest,
                  ringColor: colors.onSurface,
                ),
              ),
              if (centerLabel != null)
                Text(
                  centerLabel!,
                  style: TextStyle(
                    fontSize: size * 0.19,
                    fontWeight: FontWeight.w800,
                    color: colors.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _OrbitProgressPainter extends CustomPainter {
  const _OrbitProgressPainter({
    required this.progress,
    required this.accentColor,
    required this.trackColor,
    required this.ringColor,
  });

  final double progress;
  final Color accentColor;
  final Color trackColor;
  final Color ringColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final strokeWidth = size.width * 0.105;
    final radius = size.width / 2 - strokeWidth * 1.15;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Match the Checkpoints C opening: start at +42°, total sweep +273° -> ends at -45° (45° top-right)
    const startRad = 42.0 * math.pi / 180.0;
    const maxSweepRad = 273.0 * math.pi / 180.0;

    // Track C arc
    canvas.drawArc(
      rect,
      startRad,
      maxSweepRad,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..color = trackColor,
    );

    final effective = progress.clamp(0.0, 1.0);
    if (effective <= 0.005) {
      // Subtle center checkpoint dot when empty
      canvas.drawCircle(
        center,
        size.width * 0.08,
        Paint()..color = accentColor.withValues(alpha: 0.25),
      );
      return;
    }

    final sweep = maxSweepRad * effective;
    canvas.drawArc(
      rect,
      startRad,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt
        ..color = accentColor,
    );

    // Leading arrowhead at tip of arc
    final tipAngle = startRad + sweep;
    final tipPos = Offset(
      center.dx + radius * math.cos(tipAngle),
      center.dy + radius * math.sin(tipAngle),
    );
    // Tangent along +sweep is (-sin, cos), so direction angle = tipAngle + pi/2
    final dirAngle = effective >= 0.99
        ? -math.pi / 4 // snaps onto signature 45° diagonal on 100%!
        : tipAngle + math.pi / 2;

    canvas.save();
    canvas.translate(tipPos.dx, tipPos.dy);
    canvas.rotate(dirAngle);
    final hs = strokeWidth * 1.15;
    final arrow = Path()
      ..moveTo(hs, 0)
      ..lineTo(-hs * 0.25, -hs * 0.85)
      ..lineTo(-hs * 0.25, hs * 0.85)
      ..close();
    canvas.drawPath(arrow, Paint()..color = accentColor);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _OrbitProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.trackColor != trackColor;
  }
}

/// Branded loading indicator: the Checkpoints arrow orbits smoothly around
/// the center emerald checkpoint dot.
class CheckpointsArrowSpinner extends StatefulWidget {
  const CheckpointsArrowSpinner({
    super.key,
    this.size = 44,
  });

  final double size;

  @override
  State<CheckpointsArrowSpinner> createState() =>
      _CheckpointsArrowSpinnerState();
}

class _CheckpointsArrowSpinnerState extends State<CheckpointsArrowSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: CustomPaint(
            painter: _SpinnerPainter(
              t: _controller.value,
              primary: colors.primary,
              ringColor: colors.onSurface,
            ),
          ),
        );
      },
    );
  }
}

class _SpinnerPainter extends CustomPainter {
  const _SpinnerPainter({
    required this.t,
    required this.primary,
    required this.ringColor,
  });

  final double t;
  final Color primary;
  final Color ringColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final strokeWidth = size.width * 0.13;
    final radius = size.width / 2 - strokeWidth * 1.1;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Center emerald checkpoint dot
    canvas.drawCircle(center, size.width * 0.13, Paint()..color = primary);

    // Orbiting white arc + emerald arrowhead
    final startAngle = t * math.pi * 2;
    const sweep = math.pi * 1.35;

    canvas.drawArc(
      rect,
      startAngle,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..color = ringColor.withValues(alpha: 0.85),
    );

    final tipAngle = startAngle + sweep;
    final tipPos = Offset(
      center.dx + radius * math.cos(tipAngle),
      center.dy + radius * math.sin(tipAngle),
    );
    canvas.save();
    canvas.translate(tipPos.dx, tipPos.dy);
    canvas.rotate(tipAngle + math.pi / 2);
    final hs = strokeWidth * 1.25;
    final arrow = Path()
      ..moveTo(hs, 0)
      ..lineTo(-hs * 0.3, -hs * 0.9)
      ..lineTo(-hs * 0.3, hs * 0.9)
      ..close();
    canvas.drawPath(arrow, Paint()..color = primary);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SpinnerPainter oldDelegate) => oldDelegate.t != t;
}

/// Self-playing mini logo assembly animation used in the Checkpoint Completed
/// celebration dialog: center dot pops in and the ribbon-arrow wraps around it
/// with an elastic settle.
class CheckpointsCelebrationEmblem extends StatefulWidget {
  const CheckpointsCelebrationEmblem({
    super.key,
    this.size = 92,
  });

  final double size;

  @override
  State<CheckpointsCelebrationEmblem> createState() =>
      _CheckpointsCelebrationEmblemState();
}

class _CheckpointsCelebrationEmblemState
    extends State<CheckpointsCelebrationEmblem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final dotT = (t / 0.25).clamp(0.0, 1.0);
        final dotScale = Curves.easeOutBack.transform(dotT);
        final wrapT = ((t - 0.12) / 0.88).clamp(0.0, 1.0);
        final elasticWrap =
            const EaseInOutElasticCurve(split: 0.60, period: 0.42)
                .transform(wrapT);
        final rippleT = ((t - 0.55) / 0.45).clamp(0.0, 1.0);

        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: CustomPaint(
            painter: _MiniCelebrationPainter(
              dotScale: dotScale,
              wrapProgress: elasticWrap,
              rippleProgress: rippleT,
              isDark: isDark,
            ),
          ),
        );
      },
    );
  }
}

class _MiniCelebrationPainter extends CustomPainter {
  const _MiniCelebrationPainter({
    required this.dotScale,
    required this.wrapProgress,
    required this.rippleProgress,
    required this.isDark,
  });

  final double dotScale;
  final double wrapProgress;
  final double rippleProgress;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final ringRadius = size.width * 0.33;
    final strokeWidth = ringRadius * (72.0 / 274.0);
    final dotRadius = ringRadius * (64.0 / 274.0);
    final rect = Rect.fromCircle(center: center, radius: ringRadius);

    // Subtle emerald ripple on settle
    if (rippleProgress > 0.0 && rippleProgress < 1.0) {
      canvas.drawCircle(
        center,
        dotRadius + (size.width * 0.46 - dotRadius) * rippleProgress,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0 * (1.0 - rippleProgress)
          ..color = const Color(0xFF22C55E)
              .withValues(alpha: (1.0 - rippleProgress) * 0.5),
      );
    }

    // Center emerald checkpoint dot
    if (dotScale > 0) {
      canvas.drawCircle(
        center,
        dotRadius * dotScale,
        Paint()..color = const Color(0xFF22C55E),
      );
    }

    // Wrapping C ribbon + 45° emerald arrow
    const startRad = 42.0 * math.pi / 180.0;
    const fullSweep = 273.0 * math.pi / 180.0;
    final currentSweep = (fullSweep * wrapProgress).clamp(0.0, fullSweep * 1.04);

    if (currentSweep > 0.04) {
      canvas.drawArc(
        rect,
        startRad,
        currentSweep.clamp(0.0, fullSweep),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.butt
          ..color = isDark ? Colors.white : const Color(0xFF18171D),
      );

      final tipAngle = startRad + currentSweep.clamp(0.0, fullSweep);
      final tipPos = Offset(
        center.dx + ringRadius * math.cos(tipAngle),
        center.dy + ringRadius * math.sin(tipAngle),
      );

      // Blend tangent smoothly into the signature 45° outward diagonal near end
      final blend = ((wrapProgress - 0.78) / 0.22).clamp(0.0, 1.0);
      final tangentAngle = tipAngle + math.pi / 2;
      final outAngle = -math.pi / 4;
      final arrowAngle = tangentAngle + (outAngle - tangentAngle) * blend;
      final extension = strokeWidth * 0.75 * blend;
      final headPos = Offset(
        tipPos.dx + math.cos(outAngle) * extension,
        tipPos.dy + math.sin(outAngle) * extension,
      );

      if (blend > 0.05) {
        canvas.drawLine(
          tipPos,
          headPos,
          Paint()
            ..color = const Color(0xFF22C55E)
            ..strokeWidth = strokeWidth
            ..strokeCap = StrokeCap.butt,
        );
      }

      canvas.save();
      canvas.translate(headPos.dx, headPos.dy);
      canvas.rotate(arrowAngle);
      final hs = strokeWidth * 1.35;
      final head = Path()
        ..moveTo(hs, 0)
        ..lineTo(-hs * 0.2, -hs * 0.95)
        ..lineTo(-hs * 0.2, hs * 0.95)
        ..close();
      canvas.drawPath(head, Paint()..color = const Color(0xFF22C55E));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _MiniCelebrationPainter oldDelegate) {
    return oldDelegate.dotScale != dotScale ||
        oldDelegate.wrapProgress != wrapProgress ||
        oldDelegate.rippleProgress != rippleProgress ||
        oldDelegate.isDark != isDark;
  }
}
