import 'package:checkpoints/core/motion/checkpoints_arrow_widgets.dart';
import 'package:checkpoints/core/motion/checkpoints_motion_painter.dart';
import 'package:checkpoints/features/goals/presentation/providers/goals_di_providers.dart';
import 'package:checkpoints/features/goals/presentation/screens/splash_screen.dart';
import 'package:checkpoints/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('EaseInOutElasticCurve starts at 0, overshoots elastically, settles at 1',
      () {
    const curve = EaseInOutElasticCurve(split: 0.60, period: 0.38);

    expect(curve.transform(0.0), 0.0);
    expect(curve.transform(1.0), 1.0);

    // Mid-entry smooth progress
    final mid = curve.transform(0.35);
    expect(mid, greaterThan(0.1));
    expect(mid, lessThan(0.88));

    // Elastic arrival has genuine overshoot (> 1.0) before settling
    final samples = [
      for (var i = 65; i <= 98; i++) curve.transform(i / 100.0),
    ];
    expect(samples.any((v) => v > 1.0), isTrue);
  });

  testWidgets(
      'Mandatory first-launch splash screen cannot be cut short and replays from Settings',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const CheckpointsApp(),
      ),
    );

    // Splash is active immediately on first launch
    expect(find.byType(CheckpointsSplashScreen), findsOneWidget);

    // Mid-way through animation (~1s): tapping must NOT dismiss or cut it short
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.tapAt(const Offset(215, 466));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(CheckpointsSplashScreen), findsOneWidget);
    expect(prefs.getBool('checkpoints_first_splash_done_v1'), isNull);

    // Let full splash choreography finish naturally
    await tester.pumpAndSettle();
    expect(find.byType(CheckpointsSplashScreen), findsNothing);
    expect(prefs.getBool('checkpoints_first_splash_done_v1'), isTrue);

    // Dashboard is now interactive
    expect(find.text('Checkpoints'), findsOneWidget);
    expect(find.text('2027'), findsOneWidget);
    expect(find.text('Definir Meta del Año'), findsOneWidget);

    // Open Year Goal creator
    await tester.tap(find.text('Definir Meta del Año'));
    await tester.pumpAndSettle();

    // Create direct year goal
    await tester.enterText(
      find.byType(TextFormField).first,
      'Completar mi primer medio maratón',
    );
    final createButton = find.text('Crear Checkpoint');
    await tester.ensureVisible(createButton);
    await tester.pumpAndSettle();
    await tester.tap(createButton);
    await tester.pumpAndSettle();

    expect(find.text('Completar mi primer medio maratón'), findsOneWidget);
    expect(find.byType(CheckpointsOrbitProgress), findsOneWidget);

    // Complete Year Goal and verify animated celebration emblem & consequent CTA
    await tester.tap(find.text('Marcar lograda'));
    await tester.pumpAndSettle();

    expect(find.byType(CheckpointsCelebrationEmblem), findsOneWidget);
    expect(find.text('¡Checkpoint alcanzado!'), findsOneWidget);
    expect(find.text('Crear meta consecuente'), findsOneWidget);

    await tester.tap(find.text('Listo por ahora'));
    await tester.pumpAndSettle();

    // Navigate to Logros tab, verify all 6 categories and replayable splash button
    await tester.tap(find.text('Logros'));
    await tester.pumpAndSettle();

    expect(find.text('Personal'), findsAtLeastNWidgets(1));
    expect(find.text('Logros Físicos'), findsOneWidget);
    expect(find.text('Económicos'), findsOneWidget);
    expect(find.text('Del Carro'), findsOneWidget);
    expect(find.text('Relaciones'), findsOneWidget);
    expect(find.text('Plenitud Psicológica'), findsOneWidget);

    // Replay splash from Settings
    final replayBtn = find.text('Ver animación de inicio (Splash)');
    await tester.ensureVisible(replayBtn);
    await tester.pumpAndSettle();
    await tester.tap(replayBtn);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(CheckpointsSplashScreen), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byType(CheckpointsSplashScreen), findsNothing);
  });
}
