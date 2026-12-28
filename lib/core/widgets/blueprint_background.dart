import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Full-screen greyish architectural blueprint canvas inspired by the
/// Checkpoints charcoal blueprint icon (`#2B2F37 -> #20232A -> #16181E` in
/// dark mode, cool technical blueprint paper in light mode) with a subtle
/// drafting grid and keyline geometry.
class BlueprintBackground extends StatelessWidget {
  const BlueprintBackground({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(
            painter: _BlueprintCanvasPainter(isDark: isDark),
            size: Size.infinite,
          ),
        ),
        child,
      ],
    );
  }
}

class _BlueprintCanvasPainter extends CustomPainter {
  const _BlueprintCanvasPainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // 1. Architectural greyish blueprint base gradient
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: const [0.0, 0.52, 1.0],
        colors: isDark
            ? const [
                Color(0xFF2B2F38),
                Color(0xFF20232B),
                Color(0xFF16181E),
              ]
            : const [
                Color(0xFFEEF1F6),
                Color(0xFFE5E9F0),
                Color(0xFFDCE1EA),
              ],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    // 2. Subtle top radial sheen echoing the blueprint icon lighting
    final glowPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.0, -0.85),
        radius: 1.05,
        colors: [
          Colors.white.withValues(alpha: isDark ? 0.075 : 0.35),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, glowPaint);

    // 3. Crisp subtle architectural grid (major every 4 cells)
    final lineColor = isDark
        ? const Color(0xFFE5E9F0)
        : const Color(0xFF1F2937);
    final minorPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85
      ..color = lineColor.withValues(alpha: isDark ? 0.045 : 0.055);
    final majorPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = lineColor.withValues(alpha: isDark ? 0.085 : 0.095);

    const cell = 36.0;
    final cx = size.width / 2;
    final cy = size.height * 0.36;

    // Draw symmetric vertical grid lines anchored at horizontal center
    for (var i = 0; ; i++) {
      final dx = i * cell;
      if (cx + dx > size.width && cx - dx < 0) break;
      final paint = (i % 4 == 0) ? majorPaint : minorPaint;
      if (cx + dx <= size.width) {
        canvas.drawLine(
          Offset(cx + dx, 0),
          Offset(cx + dx, size.height),
          paint,
        );
      }
      if (i > 0 && cx - dx >= 0) {
        canvas.drawLine(
          Offset(cx - dx, 0),
          Offset(cx - dx, size.height),
          paint,
        );
      }
    }

    // Draw horizontal grid lines anchored near upper focal axis
    for (var i = 0; ; i++) {
      final dy = i * cell;
      if (cy + dy > size.height && cy - dy < 0) break;
      final paint = (i % 4 == 0) ? majorPaint : minorPaint;
      if (cy + dy <= size.height) {
        canvas.drawLine(
          Offset(0, cy + dy),
          Offset(size.width, cy + dy),
          paint,
        );
      }
      if (i > 0 && cy - dy >= 0) {
        canvas.drawLine(
          Offset(0, cy - dy),
          Offset(size.width, cy - dy),
          paint,
        );
      }
    }

    // 4. Faint architectural keyline circles & 45° diagonal accent
    final keylinePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = lineColor.withValues(alpha: isDark ? 0.055 : 0.065);

    final shortest = math.min(size.width, size.height);
    final center = Offset(cx, cy);
    canvas.drawCircle(center, shortest * 0.24, keylinePaint);
    canvas.drawCircle(center, shortest * 0.44, keylinePaint);

    final diagLen = math.max(size.width, size.height);
    canvas.drawLine(
      Offset(cx - diagLen, cy + diagLen),
      Offset(cx + diagLen, cy - diagLen),
      keylinePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _BlueprintCanvasPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
