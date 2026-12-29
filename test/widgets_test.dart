import 'package:checkpoints/core/constants/app_constants.dart';
import 'package:checkpoints/features/goals/domain/entities/goal.dart';
import 'package:checkpoints/features/goals/domain/entities/goal_enums.dart';
import 'package:checkpoints/features/goals/presentation/providers/goals_di_providers.dart';
import 'package:checkpoints/features/goals/presentation/providers/goals_state_provider.dart';
import 'package:checkpoints/features/widgets/data/home_widget_bridge.dart';
import 'package:checkpoints/features/widgets/domain/home_widget_kind.dart';
import 'package:checkpoints/features/widgets/presentation/providers/home_widget_providers.dart';
import 'package:checkpoints/features/widgets/presentation/widgets/home_widgets_settings_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeHomeWidgetBridge implements HomeWidgetBridge {
  HomeWidgetsSnapshot? lastSnapshot;
  final List<HomeWidgetKind> requestedPins = [];

  @override
  bool get isSupported => true;

  @override
  Future<void> syncWidgets(HomeWidgetsSnapshot snapshot) async {
    lastSnapshot = snapshot;
  }

  @override
  Future<bool> requestPinWidget(HomeWidgetKind kind) async {
    requestedPins.add(kind);
    return true;
  }
}

void main() {
  test('buildHomeWidgetsSnapshot populates year, month, and pinned widget slots',
      () {
    final now = DateTime(2027, 1, 10);
    final yearGoal = Goal(
      id: 'g-year',
      title: 'Fondo 2027',
      categoryId: 'economic',
      scope: GoalScope.year,
      year: 2027,
      trackingType: GoalTrackingType.progress,
      status: GoalStatus.active,
      targetValue: 100,
      currentValue: 40,
      unit: 'k',
      chainId: 'c1',
      chainOrder: 1,
      createdAt: now,
      updatedAt: now,
    );
    final monthGoal = Goal(
      id: 'g-month',
      title: '16 entrenamientos',
      categoryId: 'physical',
      scope: GoalScope.month,
      year: 2027,
      month: 1,
      trackingType: GoalTrackingType.progress,
      status: GoalStatus.active,
      targetValue: 16,
      currentValue: 8,
      unit: 'sesiones',
      chainId: 'c2',
      chainOrder: 1,
      createdAt: now,
      updatedAt: now,
    );
    final pinnedGoal = Goal(
      id: 'g-undated',
      title: 'Conocer 5 mentores',
      categoryId: 'relationships',
      scope: GoalScope.undated,
      year: 2027,
      trackingType: GoalTrackingType.direct,
      status: GoalStatus.active,
      targetValue: 1,
      currentValue: 0,
      chainId: 'c3',
      chainOrder: 1,
      createdAt: now,
      updatedAt: now,
    );

    final state = CheckpointsState(
      goals: [yearGoal, monthGoal, pinnedGoal],
      categories: AppConstants.defaultCategories,
      progressEntries: const [],
      selectedYear: 2027,
    );

    final snapshot = buildHomeWidgetsSnapshot(
      state: state,
      selectedMonth: 1,
      pinnedGoalId: pinnedGoal.id,
    );

    expect(snapshot.year.hasGoal, isTrue);
    expect(snapshot.year.title, 'Fondo 2027');
    expect(snapshot.year.percent, 40);

    expect(snapshot.month.hasGoal, isTrue);
    expect(snapshot.month.title, '16 entrenamientos');
    expect(snapshot.month.percent, 50);

    expect(snapshot.pinned.hasGoal, isTrue);
    expect(snapshot.pinned.title, 'Conocer 5 mentores');
    expect(snapshot.pinned.eyebrow, contains('SIN FECHA'));
  });

  testWidgets('HomeWidgetsSettingsCard triggers native pin for all 3 widgets',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final fakeBridge = _FakeHomeWidgetBridge();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          homeWidgetBridgeProvider.overrideWithValue(fakeBridge),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: HomeWidgetsSettingsCard(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Widgets en pantalla de inicio'), findsOneWidget);
    expect(find.text('Widget Anual'), findsOneWidget);
    expect(find.textContaining('Widget Mensual'), findsOneWidget);
    expect(find.text('Widget Fijo (Pinnear meta)'), findsOneWidget);

    final addButtons = find.text('Agregar');
    expect(addButtons, findsNWidgets(3));

    await tester.tap(addButtons.at(0));
    await tester.pumpAndSettle();
    await tester.tap(addButtons.at(1));
    await tester.pumpAndSettle();
    await tester.tap(addButtons.at(2));
    await tester.pumpAndSettle();

    expect(fakeBridge.requestedPins, [
      HomeWidgetKind.year,
      HomeWidgetKind.month,
      HomeWidgetKind.pinned,
    ]);
    expect(fakeBridge.lastSnapshot, isNotNull);
  });
}
