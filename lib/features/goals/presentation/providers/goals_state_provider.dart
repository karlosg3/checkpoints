import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../widgets/presentation/providers/home_widget_providers.dart';
import '../../data/models/checkpoint_backup_model.dart';
import '../../domain/entities/goal.dart';
import '../../domain/entities/goal_category.dart';
import '../../domain/entities/goal_enums.dart';
import '../../domain/entities/progress_entry.dart';
import '../../domain/usecases/add_progress_usecase.dart';
import '../../domain/usecases/create_consequent_goal_usecase.dart';
import '../../domain/usecases/create_goal_usecase.dart';
import '../../domain/usecases/toggle_goal_completion_usecase.dart';
import 'goals_di_providers.dart';

class CheckpointsState {
  const CheckpointsState({
    required this.goals,
    required this.categories,
    required this.progressEntries,
    this.selectedYear = AppConstants.targetYear,
  });

  final List<Goal> goals;
  final List<GoalCategory> categories;
  final List<ProgressEntry> progressEntries;
  final int selectedYear;

  List<Goal> get yearScopedGoals => goals
      .where((g) => g.year == selectedYear && g.scope == GoalScope.year)
      .toList()
    ..sort((a, b) => b.chainOrder.compareTo(a.chainOrder));

  Goal? get primaryYearGoal {
    final active = yearScopedGoals.where((g) => !g.isCompleted).firstOrNull;
    if (active != null) return active;
    return yearScopedGoals.firstOrNull;
  }

  List<Goal> goalsForMonth(int month) {
    final list = goals
        .where(
          (g) =>
              g.year == selectedYear &&
              g.scope == GoalScope.month &&
              g.month == month,
        )
        .toList();
    list.sort(_goalSort);
    return list;
  }

  List<Goal> get undatedGoals {
    final list = goals
        .where((g) => g.year == selectedYear && g.scope == GoalScope.undated)
        .toList();
    list.sort(_goalSort);
    return list;
  }

  List<Goal> get completedGoals {
    final list = goals
        .where((g) => g.year == selectedYear && g.isCompleted)
        .toList();
    list.sort((a, b) {
      final aDate = a.completedAt ?? a.updatedAt;
      final bDate = b.completedAt ?? b.updatedAt;
      return bDate.compareTo(aDate);
    });
    return list;
  }

  int get totalGoalsCount =>
      goals.where((g) => g.year == selectedYear).length;

  int get completedGoalsCount => completedGoals.length;

  int get activeGoalsCount => totalGoalsCount - completedGoalsCount;

  int get multiStepChainsCount {
    final counts = <String, int>{};
    for (final goal in goals.where((g) => g.year == selectedYear)) {
      counts[goal.chainId] = (counts[goal.chainId] ?? 0) + 1;
    }
    return counts.values.where((c) => c > 1).length;
  }

  Goal? goalById(String id) => goals.where((g) => g.id == id).firstOrNull;

  GoalCategory categoryById(String id) {
    return categories.where((c) => c.id == id).firstOrNull ??
        AppConstants.defaultCategories.first;
  }

  List<Goal> chainFor(String chainId) {
    final list = goals.where((g) => g.chainId == chainId).toList()
      ..sort((a, b) {
        final cmp = a.chainOrder.compareTo(b.chainOrder);
        if (cmp != 0) return cmp;
        return a.createdAt.compareTo(b.createdAt);
      });
    return list;
  }

  List<ProgressEntry> entriesForGoal(String goalId) {
    final list =
        progressEntries.where((e) => e.goalId == goalId).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  static int _goalSort(Goal a, Goal b) {
    if (a.isCompleted != b.isCompleted) {
      return a.isCompleted ? 1 : -1;
    }
    return b.updatedAt.compareTo(a.updatedAt);
  }
}

class CheckpointsNotifier extends AsyncNotifier<CheckpointsState> {
  @override
  Future<CheckpointsState> build() async {
    return _loadState();
  }

  Future<CheckpointsState> _loadState() async {
    final repo = ref.read(goalsRepositoryProvider);
    final results = await Future.wait([
      repo.getGoals(),
      repo.getCategories(),
      repo.getProgressEntries(),
    ]);

    final loaded = CheckpointsState(
      goals: results[0] as List<Goal>,
      categories: results[1] as List<GoalCategory>,
      progressEntries: results[2] as List<ProgressEntry>,
    );
    unawaited(syncHomeWidgetsFromRef(ref, overrideState: loaded));
    return loaded;
  }

  Future<void> refresh() async {
    state = AsyncData(await _loadState());
  }

  Future<Goal> createGoal(CreateGoalParams params) async {
    final useCase = ref.read(createGoalUseCaseProvider);
    final goal = await useCase(params);
    await refresh();
    return goal;
  }

  Future<AddProgressResult> addProgress({
    required String goalId,
    required double delta,
    String? note,
  }) async {
    final useCase = ref.read(addProgressUseCaseProvider);
    final result = await useCase(goalId: goalId, delta: delta, note: note);
    await refresh();
    return result;
  }

  Future<ToggleGoalCompletionResult> toggleGoalCompletion(String goalId) async {
    final useCase = ref.read(toggleGoalCompletionUseCaseProvider);
    final result = await useCase(goalId);
    await refresh();
    return result;
  }

  Future<Goal> createConsequentGoal(CreateConsequentGoalParams params) async {
    final useCase = ref.read(createConsequentGoalUseCaseProvider);
    final consequent = await useCase(params);
    await refresh();
    return consequent;
  }

  Future<Goal> updateGoal(Goal goal) async {
    final useCase = ref.read(updateGoalUseCaseProvider);
    final updated = await useCase(goal);
    await refresh();
    return updated;
  }

  Future<Goal> moveGoalScope({
    required String goalId,
    required GoalScope targetScope,
    int? targetMonth,
  }) async {
    final useCase = ref.read(moveGoalScopeUseCaseProvider);
    final updated = await useCase(
      goalId: goalId,
      targetScope: targetScope,
      targetMonth: targetMonth,
    );
    await refresh();
    return updated;
  }

  Future<void> deleteGoal(String goalId) async {
    final repo = ref.read(goalsRepositoryProvider);
    await repo.deleteGoal(goalId);
    if (ref.read(pinnedWidgetGoalIdProvider) == goalId) {
      await ref.read(pinnedWidgetGoalIdProvider.notifier).unpin();
    }
    await refresh();
  }

  Future<void> deleteProgressEntry({
    required String goalId,
    required String entryId,
  }) async {
    final useCase = ref.read(deleteProgressEntryUseCaseProvider);
    await useCase(goalId: goalId, entryId: entryId);
    await refresh();
  }

  Future<GoalCategory> addCustomCategory({
    required String name,
    required String iconKey,
    required int colorValue,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('El nombre de la categoría no puede estar vacío.');
    }
    final category = GoalCategory(
      id: const Uuid().v4(),
      name: trimmed,
      iconKey: iconKey,
      colorValue: colorValue,
      isDefault: false,
    );
    final repo = ref.read(goalsRepositoryProvider);
    await repo.saveCategory(category);
    await refresh();
    return category;
  }

  Future<String> exportBackupJson() async {
    final repo = ref.read(goalsRepositoryProvider);
    final snapshot = await repo.createBackupSnapshot();
    return CheckpointBackupModel.fromEntity(snapshot).toPrettyJsonString();
  }

  Future<void> importBackupJson(String rawJson) async {
    final model = CheckpointBackupModel.fromJsonString(rawJson);
    final repo = ref.read(goalsRepositoryProvider);
    await repo.restoreBackupSnapshot(model.toEntity());
    await refresh();
  }
}

final checkpointsProvider =
    AsyncNotifierProvider<CheckpointsNotifier, CheckpointsState>(
  CheckpointsNotifier.new,
);

class SelectedMonthNotifier extends Notifier<int> {
  @override
  int build() {
    final now = DateTime.now();
    return now.year == AppConstants.targetYear ? now.month : 1;
  }

  void selectMonth(int month) {
    if (month >= 1 && month <= 12) {
      state = month;
      unawaited(syncHomeWidgetsFromRef(ref, overrideMonth: month));
    }
  }
}

final selectedMonthProvider = NotifierProvider<SelectedMonthNotifier, int>(
  SelectedMonthNotifier.new,
);

class CategoryFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? categoryId) {
    state = categoryId;
  }
}

final monthlyCategoryFilterProvider =
    NotifierProvider<CategoryFilterNotifier, String?>(
  CategoryFilterNotifier.new,
);

final undatedCategoryFilterProvider =
    NotifierProvider<CategoryFilterNotifier, String?>(
  CategoryFilterNotifier.new,
);
