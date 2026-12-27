import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/motion/checkpoints_motion_painter.dart';
import '../providers/goals_di_providers.dart';

/// Tracks whether the mandatory first-launch splash animation has completed
/// and allows replaying the splash animation from Settings.
class SplashState {
  const SplashState({
    required this.isShowing,
    required this.isMandatoryFirstLaunch,
    required this.replayToken,
  });

  final bool isShowing;
  final bool isMandatoryFirstLaunch;
  final int replayToken;

  SplashState copyWith({
    bool? isShowing,
    bool? isMandatoryFirstLaunch,
    int? replayToken,
  }) {
    return SplashState(
      isShowing: isShowing ?? this.isShowing,
      isMandatoryFirstLaunch:
          isMandatoryFirstLaunch ?? this.isMandatoryFirstLaunch,
      replayToken: replayToken ?? this.replayToken,
    );
  }
}

class SplashNotifier extends Notifier<SplashState> {
  static const String _firstLaunchKey = 'checkpoints_first_splash_done_v1';

  @override
  SplashState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final hasCompletedBefore = prefs.getBool(_firstLaunchKey) ?? false;
    return SplashState(
      isShowing: true,
      isMandatoryFirstLaunch: !hasCompletedBefore,
      replayToken: 0,
    );
  }

  Future<void> markSplashCompleted() async {
    if (state.isMandatoryFirstLaunch) {
      final prefs = ref.read(sharedPreferencesProvider);
      await prefs.setBool(_firstLaunchKey, true);
    }
    state = state.copyWith(
      isShowing: false,
      isMandatoryFirstLaunch: false,
    );
  }

  void replaySplash() {
    state = SplashState(
      isShowing: true,
      isMandatoryFirstLaunch: false,
      replayToken: state.replayToken + 1,
    );
  }
}

final splashProvider = NotifierProvider<SplashNotifier, SplashState>(
  SplashNotifier.new,
);

/// Full-screen animated Splash Screen where:
/// 1. The emerald checkpoint circle appears at center over the blueprint grid.
/// 2. The ribbon-arrow sweeps in from the bottom-right corner, wraps around
///    the circle with an `easeInOut` + `elasticOut` settle to form the logo.
/// 3. After a crisp hold, the ribbon continues along its 45° trajectory out
///    toward the top-right corner, smoothly revealing the app underneath.
///
/// Always runs to completion without interruption (`PopScope(canPop: false)`).
class CheckpointsSplashScreen extends StatefulWidget {
  const CheckpointsSplashScreen({
    super.key,
    required this.onFinished,
    this.duration = const Duration(milliseconds: 2950),
  });

  final VoidCallback onFinished;
  final Duration duration;

  @override
  State<CheckpointsSplashScreen> createState() =>
      _CheckpointsSplashScreenState();
}

class _CheckpointsSplashScreenState extends State<CheckpointsSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _completed = false;

  static const _entryCurve = EaseInOutElasticCurve(split: 0.60, period: 0.38);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_completed) {
        _completed = true;
        widget.onFinished();
      }
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF14161B) : const Color(0xFFF6F7F9);

    return PopScope(
      canPop: false,
      child: AbsorbPointer(
        absorbing: true,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = constraints.biggest;
            final traj = CheckpointsSplashPainter.buildTrajectory(size);
            final logoTail = traj.logoTailNorm;
            final logoHead = traj.logoHeadNorm;
            final logoArcLen = logoHead - logoTail;

            return AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final t = _controller.value;

                // Overall backdrop fade-out only at the very end as ribbon exits
                final exitBackdropFade = t < 0.85
                    ? 1.0
                    : (1.0 - ((t - 0.85) / 0.15).clamp(0.0, 1.0));

                // Grid subtly fades in at start, fades with backdrop at end
                final gridOpacity = t < 0.18
                    ? Curves.easeOut.transform((t / 0.18).clamp(0.0, 1.0))
                    : exitBackdropFade;

                // Center emerald circle pops in at start and gently recedes on exit
                double dotScale;
                if (t < 0.15) {
                  dotScale = Curves.easeOutBack.transform(
                    (t / 0.15).clamp(0.0, 1.0),
                  );
                } else if (t < 0.84) {
                  dotScale = 1.0;
                } else {
                  final outT = ((t - 0.84) / 0.14).clamp(0.0, 1.0);
                  dotScale = 1.0 - Curves.easeInBack.transform(outT).clamp(0.0, 1.0);
                }

                // Ribbon head & tail progression across Entry -> Hold -> Exit
                double head;
                double tail;
                double settleBoost = 0.0;

                if (t < 0.10) {
                  head = 0.0;
                  tail = 0.0;
                } else if (t < 0.56) {
                  final raw = ((t - 0.10) / 0.46).clamp(0.0, 1.0);
                  final eased = _entryCurve.transform(raw);
                  head = eased * logoHead;
                  tail = (head - logoArcLen).clamp(0.0, 1.0);
                  settleBoost = ((raw - 0.55) / 0.45).clamp(0.0, 1.0);
                } else if (t < 0.72) {
                  head = logoHead;
                  tail = logoTail;
                  settleBoost = 1.0;
                } else {
                  final rawExit = ((t - 0.72) / 0.25).clamp(0.0, 1.0);
                  final headExit = Curves.easeInCubic.transform(rawExit);
                  final tailExit = Curves.easeInOutCubic.transform(rawExit);
                  head = logoHead + (1.0 - logoHead) * headExit;
                  tail = logoTail + (1.0 - logoTail) * tailExit;
                  settleBoost = (1.0 - rawExit * 2.0).clamp(0.0, 1.0);
                }

                // Arrival emerald ripple right when the ribbon locks onto the logo
                final rippleProgress =
                    t < 0.48 ? 0.0 : ((t - 0.48) / 0.24).clamp(0.0, 1.0);

                // Wordmark & 2027 badge fade in cleanly on arrival and out before exit
                double labelOpacity;
                double labelOffsetY;
                if (t < 0.46) {
                  labelOpacity = 0.0;
                  labelOffsetY = 14.0;
                } else if (t < 0.58) {
                  final local = Curves.easeOutCubic.transform(
                    ((t - 0.46) / 0.12).clamp(0.0, 1.0),
                  );
                  labelOpacity = local;
                  labelOffsetY = 14.0 * (1.0 - local);
                } else if (t < 0.72) {
                  labelOpacity = 1.0;
                  labelOffsetY = 0.0;
                } else {
                  final local = ((t - 0.72) / 0.10).clamp(0.0, 1.0);
                  labelOpacity = 1.0 - local;
                  labelOffsetY = -8.0 * local;
                }

                return Opacity(
                  opacity: exitBackdropFade.clamp(0.0, 1.0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: isDark
                            ? const [
                                Color(0xFF23262E),
                                Color(0xFF181A20),
                                Color(0xFF111217),
                              ]
                            : [
                                bgColor,
                                const Color(0xFFEDF1F5),
                              ],
                      ),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CustomPaint(
                          size: size,
                          painter: CheckpointsSplashPainter(
                            dotScale: dotScale,
                            gridOpacity: gridOpacity,
                            ribbonHeadProgress: head,
                            ribbonTailProgress: tail,
                            logoSettleBoost: settleBoost,
                            rippleProgress: rippleProgress,
                            isDark: isDark,
                          ),
                        ),
                        Positioned(
                          left: 24,
                          right: 24,
                          top: size.height / 2 + traj.ringRadius + 38,
                          child: Opacity(
                            opacity: labelOpacity.clamp(0.0, 1.0),
                            child: Transform.translate(
                              offset: Offset(0, labelOffsetY),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    AppConstants.appName,
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.headlineSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.6,
                                      color: isDark
                                          ? const Color(0xFFF4F4F5)
                                          : const Color(0xFF111318),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF22C55E)
                                          .withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: const Color(0xFF22C55E)
                                            .withValues(alpha: 0.4),
                                      ),
                                    ),
                                    child: const Text(
                                      'METAS 2027',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.2,
                                        color: Color(0xFF22C55E),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
