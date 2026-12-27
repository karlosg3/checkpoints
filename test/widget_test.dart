import 'package:checkpoints/features/goals/presentation/providers/goals_di_providers.dart';
import 'package:checkpoints/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
      'Checkpoints renders 2027 dashboard, creates a goal, completes it, and offers consequent creation',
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
    await tester.pumpAndSettle();

    // Dashboard shows branding and 2027 Year Goal hero prompt
    expect(find.text('Checkpoints'), findsOneWidget);
    expect(find.text('2027'), findsOneWidget);
    expect(find.text('Definir Meta del Año'), findsOneWidget);

    // Open Year Goal creator
    await tester.tap(find.text('Definir Meta del Año'));
    await tester.pumpAndSettle();

    // Fill title for direct year goal and save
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

    // Complete Year Goal and verify Consequent Checkpoint celebration dialog
    await tester.tap(find.text('Marcar lograda'));
    await tester.pumpAndSettle();

    expect(find.text('¡Checkpoint alcanzado!'), findsOneWidget);
    expect(find.text('Crear meta consecuente'), findsOneWidget);

    // Dismiss dialog
    await tester.tap(find.text('Listo por ahora'));
    await tester.pumpAndSettle();

    // Navigate to Logros tab and verify all 6 categories are shown
    await tester.tap(find.text('Logros'));
    await tester.pumpAndSettle();

    expect(find.text('Personal'), findsAtLeastNWidgets(1));
    expect(find.text('Logros Físicos'), findsOneWidget);
    expect(find.text('Económicos'), findsOneWidget);
    expect(find.text('Del Carro'), findsOneWidget);
    expect(find.text('Relaciones'), findsOneWidget);
    expect(find.text('Plenitud Psicológica'), findsOneWidget);
  });
}
