import '../entities/goal.dart';
import '../entities/goal_enums.dart';
import '../repositories/goals_repository.dart';

class MoveGoalScopeUseCase {
  MoveGoalScopeUseCase(this._repository);

  final GoalsRepository _repository;

  Future<Goal> call({
    required String goalId,
    required GoalScope targetScope,
    int? targetMonth,
  }) async {
    final existing = await _repository.getGoalById(goalId);
    if (existing == null) {
      throw StateError('No se encontró la meta con id $goalId.');
    }

    if (targetScope == GoalScope.month) {
      if (targetMonth == null || targetMonth < 1 || targetMonth > 12) {
        throw ArgumentError('Selecciona un mes válido (1 a 12).');
      }
    }

    final updated = existing.copyWith(
      scope: targetScope,
      month: targetScope == GoalScope.month ? targetMonth : null,
      clearMonth: targetScope != GoalScope.month,
      updatedAt: DateTime.now(),
    );

    await _repository.saveGoal(updated);
    return updated;
  }
}
