import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Custom curve that glides smoothly in with `easeInOut` and lands at the
/// center logo pose with a tactile `elasticOut` spring settle.
class EaseInOutElasticCurve extends Curve {
  const EaseInOutElasticCurve({
    this.split = 0.62,
    this.period = 0.42,
  });

  final double split;
  final double period;

  @override
  double transformInternal(double t) {
    if (t <= 0.0) return 0.0;
    if (t >= 1.0) return 1.0;

    // Smooth ease-in-out base blended into an elastic spring settle on arrival.
    if (t < split) {
      final local = t / split;
      return Curves.easeInOutCubic.transform(local) * 0.88;
    }

    final local = (t - split) / (1.0 - split);
    final elastic = ElasticOutCurve(period).transform(local);
    return 0.88 + 0.12 * elastic;
  }
}

/// Paints the Checkpoints splash choreography:
/// 1. Subtle architectural charcoal blueprint grid backdrop.
/// 2. Centered emerald checkpoint circle with arrival ripple.
/// 3. Continuous white ribbon led by the emerald arrowhead entering from the
///    bottom-right corner, orbiting the circle to form the exact Checkpoints
///    logo (with easeInOut + elastic settle), then continuing smoothly out
///    toward the top-right corner.
class CheckpointsSplashPainter extends CustomPainter {
  const CheckpointsSplashPainter({
    required this.dotScale,
    required this.gridOpacity,
    required this.ribbonHeadProgress,
    required this.ribbonTailProgress,
    required this.logoSettleBoost,
    required this.rippleProgress,
    required this.isDark,
  });

  /// Scale of the central emerald checkpoint dot (`0.0` to `1.0+`).
  final double dotScale;

  /// Opacity of the subtle architectural blueprint grid (`0.0` to `1.0`).
  final double gridOpacity;

  /// Normalized position `[0.0, 1.0]` of the leading arrowhead along the full
  /// corner-to-orbit-to-corner spline. Can overshoot slightly during elastic
  /// arrival.
  final double ribbonHeadProgress;

  /// Normalized position `[0.0, 1.0]` of the trailing tail along the full
  /// spline.
  final double ribbonTailProgress;

  /// `0..1` indicating how closely locked the logo is at center (enhances
  /// emerald arrow bevel & subtle specular finish).
  final double logoSettleBoost;

  /// `0..1` ripple expanding from the center emerald dot when the logo locks.
  final double rippleProgress;

  final bool isDark;

  /// Computes the continuous path from bottom-right corner -> C orbit -> top-right corner,
  /// returning the path plus exact normalized milestones (`logoTailNorm`, `logoHeadNorm`).
  static ({
    Path path,
    double logoTailNorm,
    double logoHeadNorm,
    double ringRadius,
    double strokeWidth,
    double dotRadius,
  }) buildTrajectory(Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final shortest = math.min(size.width, size.height);

    // Exact proportions from docs/brand/checkpoints-emblem.svg:
    // midline R = 274, stroke = 72, dot = 64 -> ratio stroke/R = 0.2628, dot/R = 0.2336
    final ringRadius = (shortest * 0.23).clamp(64.0, 118.0);
    final strokeWidth = ringRadius * (72.0 / 274.0);
    final dotRadius = ringRadius * (64.0 / 274.0);

    // C arc starts at +42° (lower-right, Flutter y-down CW angles) and sweeps
    // +273° CW around bottom (+90°), left (+180°), top (+270°) to +315° (-45°).
    const startDeg = 42.0;
    const sweepDeg = 273.0;
    final startRad = startDeg * math.pi / 180.0;
    final sweepRad = sweepDeg * math.pi / 180.0;
    final endRad = startRad + sweepRad; // 315° = -45°

    final pStart = Offset(
      cx + ringRadius * math.cos(startRad),
      cy + ringRadius * math.sin(startRad),
    );
    final pEnd = Offset(
      cx + ringRadius * math.cos(endRad),
      cy + ringRadius * math.sin(endRad),
    );

    // Tangent at pStart moving along +sweep (CW): (-sin θ, cos θ) -> down-left
    final startTan = Offset(-math.sin(startRad), math.cos(startRad));
    // Exit direction: straight along the 45° top-right diagonal (+0.707, -0.707)
    final exitDir = Offset(math.sqrt1_2, -math.sqrt1_2);

    // Segment 1: Entry ribbon gliding in from the bottom-right corner smoothly
    // curving into exact tangent alignment with pStart (C lower opening).
    final entryOrigin = Offset(size.width + strokeWidth * 2.5, size.height + strokeWidth * 2.0);
    final entryCtrl1 = Offset(
      size.width * 0.88,
      cy + ringRadius * 0.20,
    );
    final entryCtrl2 = Offset(
      pStart.dx - startTan.dx * ringRadius * 1.15,
      pStart.dy - startTan.dy * ringRadius * 1.15,
    );

    final entryPath = Path()
      ..moveTo(entryOrigin.dx, entryOrigin.dy)
      ..cubicTo(
        entryCtrl1.dx,
        entryCtrl1.dy,
        entryCtrl2.dx,
        entryCtrl2.dy,
        pStart.dx,
        pStart.dy,
      );
    final entryLen = entryPath.computeMetrics().first.length;

    // Segment 2: Exact Checkpoints C orbit around the center circle.
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: ringRadius);
    final orbitPath = Path()..arcTo(rect, startRad, sweepRad, true);
    final orbitLen = orbitPath.computeMetrics().first.length;

    // Segment 3: Smooth transition off the upper C terminal straight along the
    // 45° diagonal out past the top-right corner of the viewport.
    final exitDist =
        math.sqrt(size.width * size.width + size.height * size.height) * 0.78 +
        strokeWidth * 3;
    final logoArrowOffset = ringRadius * 0.34; // resting arrow shaft extension
    final pLogoTip = Offset(
      pEnd.dx + exitDir.dx * logoArrowOffset,
      pEnd.dy + exitDir.dy * logoArrowOffset,
    );
    final pExitFar = Offset(
      pEnd.dx + exitDir.dx * exitDist,
      pEnd.dy + exitDir.dy * exitDist,
    );

    // Combine into a single continuous Path so PathMetrics extracts seamlessly.
    final fullPath = Path()
      ..moveTo(entryOrigin.dx, entryOrigin.dy)
      ..cubicTo(
        entryCtrl1.dx,
        entryCtrl1.dy,
        entryCtrl2.dx,
        entryCtrl2.dy,
        pStart.dx,
        pStart.dy,
      )
      ..arcTo(rect, startRad, sweepRad, false)
      ..lineTo(pLogoTip.dx, pLogoTip.dy)
      ..lineTo(pExitFar.dx, pExitFar.dy);

    final totalLen = fullPath.computeMetrics().first.length;
    final logoTailNorm = entryLen / totalLen;
    final logoHeadNorm = (entryLen + orbitLen + logoArrowOffset) / totalLen;

    return (
      path: fullPath,
      logoTailNorm: logoTailNorm,
      logoHeadNorm: logoHeadNorm,
      ringRadius: ringRadius,
      strokeWidth: strokeWidth,
      dotRadius: dotRadius,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final traj = buildTrajectory(size);

    // 1. Subtle architectural blueprint grid backdrop
    if (gridOpacity > 0.005) {
      _paintBlueprintBackdrop(canvas, size, center, traj.ringRadius);
    }

    // 2. Arrival ripple ring from the center emerald dot
    if (rippleProgress > 0.0 && rippleProgress < 1.0) {
      final rippleRadius =
          traj.dotRadius + (traj.ringRadius * 1.45 - traj.dotRadius) * rippleProgress;
      final ripplePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5 * (1.0 - rippleProgress)
        ..color = const Color(0xFF22C55E)
            .withValues(alpha: (1.0 - rippleProgress) * 0.45);
      canvas.drawCircle(center, rippleRadius, ripplePaint);
    }

    // 3. Extract active ribbon segment from PathMetrics
    final metrics = traj.path.computeMetrics().toList();
    if (metrics.isNotEmpty) {
      final metric = metrics.first;
      final totalLen = metric.length;

      final rawTail = (ribbonTailProgress * totalLen).clamp(0.0, totalLen);
      final rawHead = (ribbonHeadProgress * totalLen).clamp(0.0, totalLen);

      if (rawHead - rawTail > 2.0) {
        final emeraldLeadLen = traj.strokeWidth * 1.45;
        final whiteEnd = math.max(rawTail, rawHead - emeraldLeadLen * 0.65);

        // Grounded soft shadow beneath ribbon
        final fullSegment = metric.extractPath(rawTail, rawHead);
        canvas.drawPath(
          fullSegment.shift(const Offset(0, 6)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = traj.strokeWidth
            ..strokeCap = StrokeCap.butt
            ..strokeJoin = StrokeJoin.round
            ..color = Colors.black.withValues(alpha: isDark ? 0.32 : 0.12)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
        );

        // White/ivory ribbon body
        if (whiteEnd > rawTail + 1.0) {
          final whitePath = metric.extractPath(rawTail, whiteEnd);
          final whitePaint = Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = traj.strokeWidth
            ..strokeCap = StrokeCap.butt
            ..strokeJoin = StrokeJoin.round
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? const [Color(0xFFFFFFFF), Color(0xFFE6EAF0)]
                  : const [Color(0xFF18171D), Color(0xFF2B2A35)],
            ).createShader(Rect.fromCircle(center: center, radius: traj.ringRadius * 1.4));
          canvas.drawPath(whitePath, whitePaint);
        }

        // Emerald leading neck connecting cleanly into the arrowhead
        final neckStart = math.max(rawTail, rawHead - emeraldLeadLen);
        final emeraldPath = metric.extractPath(neckStart, rawHead);
        final emeraldPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = traj.strokeWidth
          ..strokeCap = StrokeCap.butt
          ..strokeJoin = StrokeJoin.round
          ..shader = const LinearGradient(
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
            colors: [Color(0xFF16A34A), Color(0xFF22C55E), Color(0xFF34D399)],
          ).createShader(
            Rect.fromCircle(center: center, radius: traj.ringRadius * 1.8),
          );
        canvas.drawPath(emeraldPath, emeraldPaint);

        // Crisp emerald right-angled Checkpoints arrowhead at exact leading tangent
        final tangent = metric.getTangentForOffset(rawHead);
        if (tangent != null) {
          _paintArrowhead(
            canvas: canvas,
            tipBase: tangent.position,
            angle: -tangent.angle,
            strokeWidth: traj.strokeWidth,
          );
        }
      }
    }

    // 4. Center emerald checkpoint dot
    if (dotScale > 0.001) {
      final r = traj.dotRadius * dotScale;
      canvas.drawCircle(
        center + const Offset(0, 5),
        r,
        Paint()
          ..color = Colors.black.withValues(alpha: isDark ? 0.34 : 0.14)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );

      final dotPaint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [Color(0xFF16A34A), Color(0xFF22C55E), Color(0xFF34D399)],
        ).createShader(Rect.fromCircle(center: center, radius: r));
      canvas.drawCircle(center, r, dotPaint);

      final rimPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0xFF6EE7B7).withValues(alpha: 0.75);
      canvas.drawCircle(center, r - 0.75, rimPaint);
    }
  }

  void _paintArrowhead({
    required Canvas canvas,
    required Offset tipBase,
    required double angle,
    required double strokeWidth,
  }) {
    canvas.save();
    canvas.translate(tipBase.dx, tipBase.dy);
    canvas.rotate(angle);

    // Right-angled triangular arrowhead matching docs/brand/checkpoints-emblem.svg
    final halfWing = strokeWidth * 1.45;
    final tipForward = strokeWidth * 1.45;

    final headPath = Path()
      ..moveTo(tipForward, 0)
      ..lineTo(0, -halfWing)
      ..lineTo(0, halfWing)
      ..close();

    // Subtle shadow
    canvas.drawPath(
      headPath.shift(const Offset(0, 4)),
      Paint()
        ..color = Colors.black.withValues(alpha: isDark ? 0.30 : 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: const [Color(0xFF16A34A), Color(0xFF22C55E), Color(0xFF34D399)],
      ).createShader(
        Rect.fromLTRB(-4, -halfWing, tipForward, halfWing),
      );
    canvas.drawPath(headPath, fillPaint);

    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFF6EE7B7).withValues(alpha: 0.7);
    canvas.drawPath(headPath, strokePaint);

    canvas.restore();
  }

  void _paintBlueprintBackdrop(
    Canvas canvas,
    Size size,
    Offset center,
    double ringRadius,
  ) {
    final gridColor = isDark
        ? const Color(0xFFE5E9F0)
        : const Color(0xFF18171D);
    final baseAlpha = (isDark ? 0.085 : 0.055) * gridOpacity;

    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = gridColor.withValues(alpha: baseAlpha);

    final majorPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = gridColor.withValues(alpha: baseAlpha * 1.45);

    // 8x8 architectural grid centered on the logo
    final cell = ringRadius * 0.435;
    for (var i = -5; i <= 5; i++) {
      final paint = i == 0 ? majorPaint : linePaint;
      final x = center.dx + i * cell;
      final y = center.dy + i * cell;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }

    // 3 concentric keyline circles (matching blueprint-app-icon 1x, 2x, 3x)
    canvas.drawCircle(center, cell, linePaint);
    canvas.drawCircle(center, ringRadius - ringRadius * 0.131, majorPaint);
    canvas.drawCircle(center, ringRadius * 1.30, linePaint);

    // 2 corner-to-corner 45° diagonals through center
    final diag = math.max(size.width, size.height);
    canvas.drawLine(
      Offset(center.dx - diag, center.dy - diag),
      Offset(center.dx + diag, center.dy + diag),
      linePaint,
    );
    canvas.drawLine(
      Offset(center.dx - diag, center.dy + diag),
      Offset(center.dx + diag, center.dy - diag),
      linePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CheckpointsSplashPainter oldDelegate) {
    return oldDelegate.dotScale != dotScale ||
        oldDelegate.gridOpacity != gridOpacity ||
        oldDelegate.ribbonHeadProgress != ribbonHeadProgress ||
        oldDelegate.ribbonTailProgress != ribbonTailProgress ||
        oldDelegate.logoSettleBoost != logoSettleBoost ||
        oldDelegate.rippleProgress != rippleProgress ||
        oldDelegate.isDark != isDark;
  }
}
