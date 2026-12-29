import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/formatters.dart';
import '../../../goals/domain/entities/goal.dart';
import '../../../goals/domain/entities/goal_enums.dart';
import '../../../goals/presentation/providers/goals_di_providers.dart';
import '../../../goals/presentation/providers/goals_state_provider.dart';
import '../../data/home_widget_bridge.dart';
import '../../domain/home_widget_kind.dart';

const String _pinnedWidgetGoalKey = 'checkpoints_pinned_widget_goal_id_v1';

final homeWidgetBridgeProvider = Provider<HomeWidgetBridge>((ref) {
  return AndroidHomeWidgetBridge();
});

class PinnedWidgetGoalNotifier extends Notifier<String?> {
  @override
  String? build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final raw = prefs.getString(_pinnedWidgetGoalKey);
    if (raw == null || raw.isEmpty) return null;
    return raw;
  }

  Future<void> pinGoal(String goalId) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_pinnedWidgetGoalKey, goalId);
    state = goalId;
  }

  Future<void> unpin() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.remove(_pinnedWidgetGoalKey);
    state = null;
  }
}

final pinnedWidgetGoalIdProvider =
    NotifierProvider<PinnedWidgetGoalNotifier, String?>(
  PinnedWidgetGoalNotifier.new,
);

/// Builds the complete widget payload snapshot from current goals state.
HomeWidgetsSnapshot buildHomeWidgetsSnapshot({
  required CheckpointsState state,
  required int selectedMonth,
  required String? pinnedGoalId,
}) {
  final yearGoal = state.primaryYearGoal;
  final monthGoals = state.goalsForMonth(selectedMonth);
  final featuredMonthGoal =
      monthGoals.where((g) => !g.isCompleted).firstOrNull ??
          monthGoals.firstOrNull;
  final extraMonthCount = monthGoals.length > 1 ? monthGoals.length - 1 : 0;
  final pinnedGoal =
      pinnedGoalId == null ? null : state.goalById(pinnedGoalId);

  return HomeWidgetsSnapshot(
    year: _slotForGoal(
      eyebrow: 'META DEL AÑO ${state.selectedYear}',
      emptyTitle: 'Define tu Meta de ${state.selectedYear}',
      emptyMetric: 'Toca para definir tu brújula anual',
      goal: yearGoal,
      state: state,
    ),
    month: _slotForGoal(
      eyebrow:
          'META DEL MES · ${AppConstants.monthName(selectedMonth).toUpperCase()}',
      emptyTitle: 'Sin meta en ${AppConstants.monthName(selectedMonth)}',
      emptyMetric: 'Toca para definir tu meta mensual',
      goal: featuredMonthGoal,
      state: state,
      footerNote: extraMonthCount > 0
          ? '+$extraMonthCount ${extraMonthCount == 1 ? 'meta más' : 'metas más'} este mes'
          : null,
    ),
    pinned: _slotForGoal(
      eyebrow: pinnedGoal == null
          ? 'META FIJADA'
          : 'META FIJADA · ${_scopeShortLabel(pinnedGoal)}',
      emptyTitle: 'Sin meta fijada',
      emptyMetric: 'Usa "Pinnear meta" en cualquier Checkpoint',
      goal: pinnedGoal,
      state: state,
    ),
  );
}

HomeWidgetSlotPayload _slotForGoal({
  required String eyebrow,
  required String emptyTitle,
  required String emptyMetric,
  required Goal? goal,
  required CheckpointsState state,
  String? footerNote,
}) {
  if (goal == null) {
    return HomeWidgetSlotPayload(
      eyebrow: eyebrow,
      title: emptyTitle,
      categoryLabel: 'Checkpoints',
      metricLabel: emptyMetric,
      percent: 0,
      hasGoal: false,
      isCompleted: false,
      isProgressBased: false,
      footerNote: footerNote,
    );
  }

  final category = state.categoryById(goal.categoryId);
  final percent = (goal.progressRatio * 100).round().clamp(0, 100);
  final metricLabel = goal.isProgressBased
      ? '${AppFormatters.formatMetricWithUnit(goal.currentValue, goal.unit)} / ${AppFormatters.formatMetricWithUnit(goal.targetValue, goal.unit)}'
      : (goal.isCompleted ? 'Checkpoint logrado' : 'Meta directa · Activa');

  return HomeWidgetSlotPayload(
    eyebrow: eyebrow,
    title: goal.title,
    categoryLabel: category.name,
    metricLabel: metricLabel,
    percent: percent,
    hasGoal: true,
    isCompleted: goal.isCompleted,
    isProgressBased: goal.isProgressBased,
    goalId: goal.id,
    footerNote: footerNote,
  );
}

String _scopeShortLabel(Goal goal) => switch (goal.scope) {
      GoalScope.year => 'AÑO ${goal.year}',
      GoalScope.month => AppConstants.monthName(goal.month ?? 1).toUpperCase(),
      GoalScope.undated => 'SIN FECHA',
    };

/// Synchronizes all three Android home-screen widgets with current state.
Future<void> syncHomeWidgetsFromRef(
  Ref ref, {
  CheckpointsState? overrideState,
  int? overrideMonth,
  String? overridePinnedGoalId,
  bool hasOverridePinnedGoalId = false,
}) async {
  final state = overrideState ?? ref.read(checkpointsProvider).asData?.value;
  if (state == null) return;
  final int selectedMonth = overrideMonth ?? ref.read(selectedMonthProvider);
  final pinnedGoalId = hasOverridePinnedGoalId
      ? overridePinnedGoalId
      : ref.read(pinnedWidgetGoalIdProvider);

  final snapshot = buildHomeWidgetsSnapshot(
    state: state,
    selectedMonth: selectedMonth,
    pinnedGoalId: pinnedGoalId,
  );
  await ref.read(homeWidgetBridgeProvider).syncWidgets(snapshot);
}

/// Synchronizes widgets from a WidgetRef (UI callbacks).
Future<void> syncHomeWidgetsFromWidgetRef(WidgetRef ref) async {
  final state = ref.read(checkpointsProvider).asData?.value;
  if (state == null) return;
  final selectedMonth = ref.read(selectedMonthProvider);
  final pinnedGoalId = ref.read(pinnedWidgetGoalIdProvider);
  final snapshot = buildHomeWidgetsSnapshot(
    state: state,
    selectedMonth: selectedMonth,
    pinnedGoalId: pinnedGoalId,
  );
  await ref.read(homeWidgetBridgeProvider).syncWidgets(snapshot);
}

/// Pins [goal] to the Pinned Goal widget, syncs all widgets immediately, and
/// asks Android to show the native "Add widget to Home screen" prompt.
Future<void> pinGoalAndCreateWidget({
  required BuildContext context,
  required WidgetRef ref,
  required Goal goal,
}) async {
  await ref.read(pinnedWidgetGoalIdProvider.notifier).pinGoal(goal.id);
  await syncHomeWidgetsFromWidgetRef(ref);
  final prompted = await ref
      .read(homeWidgetBridgeProvider)
      .requestPinWidget(HomeWidgetKind.pinned);

  if (!context.mounted) return;
  final message = prompted
      ? 'Meta fijada. Confirma para agregar el widget a tu pantalla de inicio.'
      : 'Meta fijada para el widget. Agrégalo desde Widgets → Checkpoints en tu inicio.';
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}

/// Requests Android to pin a specific widget kind (Year, Month, or Pinned).
Future<void> requestAddHomeWidget({
  required BuildContext context,
  required WidgetRef ref,
  required HomeWidgetKind kind,
  required String label,
}) async {
  await syncHomeWidgetsFromWidgetRef(ref);
  final prompted =
      await ref.read(homeWidgetBridgeProvider).requestPinWidget(kind);

  if (!context.mounted) return;
  final message = prompted
      ? 'Confirma en Android para fijar "$label" en tu pantalla de inicio.'
      : 'Tu launcher no permite fijar directo: mantén presionado el inicio → Widgets → Checkpoints.';
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}
