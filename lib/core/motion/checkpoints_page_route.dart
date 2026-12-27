import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Custom page transition echoing Checkpoints' signature 45° upward-right
/// arrow direction with a subtle emerald arrow glide accent.
Route<T> checkpointsArrowRoute<T>({
  required WidgetBuilder builder,
}) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 340),
    reverseTransitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (context, animation, secondaryAnimation) => builder(context),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );

      // Subtle diagonal 45° entrance matching the Checkpoints emerald arrow
      final slide = Tween<Offset>(
        begin: const Offset(0.06, 0.04),
        end: Offset.zero,
      ).animate(curved);

      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: slide,
          child: Stack(
            children: [
              child,
              if (animation.status == AnimationStatus.forward &&
                  animation.value > 0.0 &&
                  animation.value < 0.92)
                IgnorePointer(
                  child: _ArrowSweepOverlay(progress: curved.value),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _ArrowSweepOverlay extends StatelessWidget {
  const _ArrowSweepOverlay({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.infinite,
      painter: _ArrowSweepPainter(progress: progress),
    );
  }
}

class _ArrowSweepPainter extends CustomPainter {
  const _ArrowSweepPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final fade = (1.0 - progress).clamp(0.0, 1.0);
    if (fade <= 0.02) return;

    final start = Offset(size.width * 0.72, size.height * 0.24);
    final travel = size.width * 0.24 * progress;
    final dir = Offset(math.sqrt1_2, -math.sqrt1_2);
    final tip = start + dir * travel;
    final tail = tip - dir * (28.0 * fade);

    final paint = Paint()
      ..color = const Color(0xFF22C55E).withValues(alpha: fade * 0.42)
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(tail, tip, paint);

    canvas.save();
    canvas.translate(tip.dx, tip.dy);
    canvas.rotate(-math.pi / 4);
    final head = Path()
      ..moveTo(8, 0)
      ..lineTo(-2, -6)
      ..lineTo(-2, 6)
      ..close();
    canvas.drawPath(
      head,
      Paint()..color = const Color(0xFF22C55E).withValues(alpha: fade * 0.55),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ArrowSweepPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
