import '../entities/goal.dart';
import '../entities/goal_enums.dart';
import '../repositories/goals_repository.dart';

class UpdateGoalUseCase {
  UpdateGoalUseCase(this._repository);

  final GoalsRepository _repository;

  Future<Goal> call(Goal goal) async {
    final trimmedTitle = goal.title.trim();
    if (trimmedTitle.isEmpty) {
      throw ArgumentError('El título de la meta no puede estar vacío.');
    }
    if (goal.scope == GoalScope.month &&
        (goal.month == null || goal.month! < 1 || goal.month! > 12)) {
      throw ArgumentError('Selecciona un mes válido (1 a 12).');
    }
    if (goal.trackingType == GoalTrackingType.progress &&
        goal.targetValue <= 0) {
      throw ArgumentError('El valor objetivo debe ser mayor a 0.');
    }

    final normalized = goal.copyWith(
      title: trimmedTitle,
      month: goal.scope == GoalScope.month ? goal.month : null,
      clearMonth: goal.scope != GoalScope.month,
      updatedAt: DateTime.now(),
    );
    await _repository.saveGoal(normalized);
    return normalized;
  }
}

class DeleteProgressEntryUseCase {
  DeleteProgressEntryUseCase(this._repository);

  final GoalsRepository _repository;

  Future<Goal?> call({
    required String goalId,
    required String entryId,
  }) async {
    final goal = await _repository.getGoalById(goalId);
    if (goal == null) return null;

    final entries = await _repository.getProgressEntries(goalId: goalId);
    final entry = entries.where((e) => e.id == entryId).firstOrNull;
    if (entry == null) return goal;

    await _repository.deleteProgressEntry(entryId);

    final nextValue = (goal.currentValue - entry.delta).clamp(0.0, double.infinity);
    final stillCompleted = nextValue >= goal.targetValue;
    final updated = goal.copyWith(
      currentValue: nextValue,
      status: stillCompleted ? GoalStatus.completed : GoalStatus.active,
      clearCompletedAt: !stillCompleted,
      updatedAt: DateTime.now(),
    );
    await _repository.saveGoal(updated);
    return updated;
  }
}

class GetGoalChainUseCase {
  GetGoalChainUseCase(this._repository);

  final GoalsRepository _repository;

  Future<List<Goal>> call(String chainId) async {
    final goals = await _repository.getGoals();
    final chain = goals.where((g) => g.chainId == chainId).toList()
      ..sort((a, b) {
        final orderCmp = a.chainOrder.compareTo(b.chainOrder);
        if (orderCmp != 0) return orderCmp;
        return a.createdAt.compareTo(b.createdAt);
      });
    return chain;
  }
}
