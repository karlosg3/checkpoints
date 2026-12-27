import '../entities/goal.dart';
import '../entities/goal_enums.dart';
import '../repositories/goals_repository.dart';

class ToggleGoalCompletionResult {
  const ToggleGoalCompletionResult({
    required this.goal,
    required this.justCompleted,
  });

  final Goal goal;
  final bool justCompleted;
}

class ToggleGoalCompletionUseCase {
  ToggleGoalCompletionUseCase(this._repository);

  final GoalsRepository _repository;

  Future<ToggleGoalCompletionResult> call(String goalId) async {
    final existing = await _repository.getGoalById(goalId);
    if (existing == null) {
      throw StateError('No se encontró la meta con id $goalId.');
    }

    final now = DateTime.now();
    if (existing.isCompleted) {
      final reopened = existing.copyWith(
        status: GoalStatus.active,
        clearCompletedAt: true,
        updatedAt: now,
      );
      await _repository.saveGoal(reopened);
      return ToggleGoalCompletionResult(goal: reopened, justCompleted: false);
    }

    final completed = existing.copyWith(
      status: GoalStatus.completed,
      currentValue: existing.isProgressBased &&
              existing.currentValue < existing.targetValue
          ? existing.targetValue
          : existing.currentValue,
      completedAt: now,
      updatedAt: now,
    );

    await _repository.saveGoal(completed);
    return ToggleGoalCompletionResult(goal: completed, justCompleted: true);
  }
}
