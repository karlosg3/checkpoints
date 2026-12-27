import 'package:uuid/uuid.dart';

import '../entities/goal.dart';
import '../entities/goal_enums.dart';
import '../entities/progress_entry.dart';
import '../repositories/goals_repository.dart';

class AddProgressResult {
  const AddProgressResult({
    required this.goal,
    required this.entry,
    required this.justCompleted,
  });

  final Goal goal;
  final ProgressEntry entry;
  final bool justCompleted;
}

class AddProgressUseCase {
  AddProgressUseCase(this._repository, {Uuid? uuid})
      : _uuid = uuid ?? const Uuid();

  final GoalsRepository _repository;
  final Uuid _uuid;

  Future<AddProgressResult> call({
    required String goalId,
    required double delta,
    String? note,
  }) async {
    if (delta == 0) {
      throw ArgumentError('El incremento de progreso debe ser diferente de 0.');
    }

    final existing = await _repository.getGoalById(goalId);
    if (existing == null) {
      throw StateError('No se encontró la meta con id $goalId.');
    }
    if (!existing.isProgressBased) {
      throw StateError('Solo se puede sumar progreso a metas por progreso.');
    }

    final now = DateTime.now();
    final nextValue = (existing.currentValue + delta).clamp(0.0, double.infinity);
    final actualDelta = nextValue - existing.currentValue;
    final wasCompleted = existing.isCompleted;
    final reachedTarget = nextValue >= existing.targetValue;
    final justCompleted = !wasCompleted && reachedTarget;

    final updatedStatus = reachedTarget
        ? GoalStatus.completed
        : (wasCompleted ? GoalStatus.active : existing.status);

    final updatedGoal = existing.copyWith(
      currentValue: nextValue,
      status: updatedStatus,
      completedAt: justCompleted
          ? now
          : (updatedStatus == GoalStatus.active ? null : existing.completedAt),
      clearCompletedAt: updatedStatus == GoalStatus.active,
      updatedAt: now,
    );

    final cleanedNote = note?.trim();
    final entry = ProgressEntry(
      id: _uuid.v4(),
      goalId: existing.id,
      delta: actualDelta,
      note: (cleanedNote == null || cleanedNote.isEmpty) ? null : cleanedNote,
      createdAt: now,
    );

    await _repository.saveProgressEntry(entry);
    await _repository.saveGoal(updatedGoal);

    return AddProgressResult(
      goal: updatedGoal,
      entry: entry,
      justCompleted: justCompleted,
    );
  }
}
