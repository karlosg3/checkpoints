import 'package:checkpoints/core/motion/checkpoints_arrow_widgets.dart';
import 'package:checkpoints/core/motion/checkpoints_motion_painter.dart';
import 'package:checkpoints/core/widgets/blueprint_background.dart';
import 'package:checkpoints/features/goals/presentation/providers/goals_di_providers.dart';
import 'package:checkpoints/features/goals/presentation/screens/splash_screen.dart';
import 'package:checkpoints/features/updates/domain/entities/app_release.dart';
import 'package:checkpoints/features/updates/domain/entities/semantic_version.dart';
import 'package:checkpoints/features/updates/domain/entities/update_check_result.dart';
import 'package:checkpoints/features/updates/domain/repositories/update_repository.dart';
import 'package:checkpoints/features/updates/presentation/providers/update_providers.dart';
import 'package:checkpoints/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeUpdateRepository implements UpdateRepository {
  _FakeUpdateRepository(this.latest);

  final AppRelease? latest;

  @override
  bool get supportsInAppInstall => false;

  @override
  Future<SemanticVersion> getCurrentVersion() async =>
      const SemanticVersion(major: 1, minor: 0, patch: 2, buildNumber: 3);

  @override
  Future<AppRelease?> fetchLatestRelease() async => latest;

  @override
  Future<void> cleanupCachedUpdates() async {}

  @override
  Future<String> downloadAndVerifyApk(
    AppRelease release, {
    DownloadProgressCallback? onProgress,
    void Function()? onVerifying,
    UpdateCancelToken? cancelToken,
  }) async =>
      '/tmp/fake.apk';

  @override
  Future<bool> canInstallPackages() async => true;

  @override
  Future<void> openInstallPermissionSettings() async {}

  @override
  Future<void> installApk(String filePath) async {}
}

void main() {
  test('EaseInOutElasticCurve starts at 0, overshoots elastically, settles at 1',
      () {
    const curve = EaseInOutElasticCurve(split: 0.60, period: 0.38);

    expect(curve.transform(0.0), 0.0);
    expect(curve.transform(1.0), 1.0);

    final mid = curve.transform(0.35);
    expect(mid, greaterThan(0.1));
    expect(mid, lessThan(0.88));

    final samples = [
      for (var i = 65; i <= 98; i++) curve.transform(i / 100.0),
    ];
    expect(samples.any((v) => v > 1.0), isTrue);
  });

  testWidgets(
      'Splash, blueprint background, Year+Month Dashboard, dedicated Goals list, and Logros flow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final fakeRelease = AppRelease(
      tagName: 'v1.1.0',
      version: const SemanticVersion(major: 1, minor: 1, patch: 0, buildNumber: 4),
      name: 'Checkpoints v1.1.0',
      notes: 'Mejoras de rendimiento',
      htmlUrl: 'https://github.com/karlosg3/checkpoints/releases/tag/v1.1.0',
      apkFileName: 'checkpoints-v1.1.0-android.apk',
      apkDownloadUrl:
          'https://github.com/karlosg3/checkpoints/releases/download/v1.1.0/checkpoints-v1.1.0-android.apk',
      publishedAt: DateTime(2027, 2, 1),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          updateRepositoryProvider.overrideWithValue(
            _FakeUpdateRepository(fakeRelease),
          ),
        ],
        child: const CheckpointsApp(),
      ),
    );

    // Splash is active immediately on first launch and cannot be interrupted
    expect(find.byType(CheckpointsSplashScreen), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.tapAt(const Offset(215, 466));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(CheckpointsSplashScreen), findsOneWidget);
    expect(prefs.getBool('checkpoints_first_splash_done_v1'), isNull);

    // Let full splash choreography finish naturally
    await tester.pumpAndSettle();
    expect(find.byType(CheckpointsSplashScreen), findsNothing);
    expect(prefs.getBool('checkpoints_first_splash_done_v1'), isTrue);

    // Blueprint background wraps the app
    expect(find.byType(BlueprintBackground), findsOneWidget);

    // Dashboard shows ONLY Year Goal + Month Goal (+ update banner)
    expect(find.text('Checkpoints'), findsOneWidget);
    expect(find.text('2027'), findsOneWidget);
    expect(find.text('Actualización v1.1.0 disponible'), findsOneWidget);
    expect(find.text('Definir Meta del Año'), findsOneWidget);
    expect(find.text('Definir Meta del Mes'), findsOneWidget);

    // Open Year Goal creator
    await tester.tap(find.text('Definir Meta del Año'));
    await tester.pumpAndSettle();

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

    // Navigate to dedicated Goals list tab (Metas)
    await tester.tap(find.text('Metas'));
    await tester.pumpAndSettle();
    expect(find.text('Metas 2027'), findsOneWidget);
    expect(find.text('Por mes'), findsOneWidget);
    expect(find.text('Sin fecha'), findsOneWidget);
    expect(find.text('Completar mi primer medio maratón'), findsOneWidget);

    // Navigate to Logros tab, verify all 6 categories, Updates card, and replayable splash
    await tester.tap(find.text('Logros'));
    await tester.pumpAndSettle();

    expect(find.text('Personal'), findsAtLeastNWidgets(1));
    expect(find.text('Logros Físicos'), findsOneWidget);
    expect(find.text('Económicos'), findsOneWidget);
    expect(find.text('Del Carro'), findsOneWidget);
    expect(find.text('Relaciones'), findsOneWidget);
    expect(find.text('Plenitud Psicológica'), findsOneWidget);

    final scrollable = find.byType(Scrollable).last;
    final updatesHeading = find.text('Actualizaciones');
    await tester.scrollUntilVisible(
      updatesHeading,
      250,
      scrollable: scrollable,
    );
    await tester.pumpAndSettle();
    expect(updatesHeading, findsOneWidget);
    expect(find.text('Instalar v1.1.0'), findsOneWidget);

    // Replay splash from Settings
    final replayBtn = find.text('Ver animación de inicio (Splash)');
    await tester.scrollUntilVisible(
      replayBtn,
      -200,
      scrollable: scrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(replayBtn);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(CheckpointsSplashScreen), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byType(CheckpointsSplashScreen), findsNothing);
  });
}
