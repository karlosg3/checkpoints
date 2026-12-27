import 'package:uuid/uuid.dart';

import '../entities/goal.dart';
import '../entities/goal_enums.dart';
import '../repositories/goals_repository.dart';

class CreateGoalParams {
  const CreateGoalParams({
    required this.title,
    required this.year,
    required this.scope,
    required this.categoryId,
    required this.trackingType,
    this.description,
    this.month,
    this.initialValue = 0,
    this.targetValue = 1,
    this.unit = '',
    this.stepPresets = const [1, 5, 10],
  });

  final String title;
  final String? description;
  final int year;
  final GoalScope scope;
  final int? month;
  final String categoryId;
  final GoalTrackingType trackingType;
  final double initialValue;
  final double targetValue;
  final String unit;
  final List<double> stepPresets;
}

class CreateGoalUseCase {
  CreateGoalUseCase(this._repository, {Uuid? uuid})
      : _uuid = uuid ?? const Uuid();

  final GoalsRepository _repository;
  final Uuid _uuid;

  Future<Goal> call(CreateGoalParams params) async {
    final trimmedTitle = params.title.trim();
    if (trimmedTitle.isEmpty) {
      throw ArgumentError('El título de la meta no puede estar vacío.');
    }

    if (params.scope == GoalScope.month) {
      final month = params.month;
      if (month == null || month < 1 || month > 12) {
        throw ArgumentError(
          'Las metas mensuales requieren un mes válido (1 a 12).',
        );
      }
    }

    if (params.trackingType == GoalTrackingType.progress &&
        params.targetValue <= 0) {
      throw ArgumentError(
        'El objetivo de una meta por progreso debe ser mayor a 0.',
      );
    }

    final now = DateTime.now();
    final id = _uuid.v4();
    final normalizedInitial = params.initialValue < 0 ? 0.0 : params.initialValue;
    final isAlreadyCompleted = params.trackingType == GoalTrackingType.progress &&
        normalizedInitial >= params.targetValue;

    final cleanedPresets = params.stepPresets
        .where((v) => v > 0)
        .toSet()
        .toList()
      ..sort();

    final goal = Goal(
      id: id,
      title: trimmedTitle,
      description: _cleanOptionalText(params.description),
      year: params.year,
      scope: params.scope,
      month: params.scope == GoalScope.month ? params.month : null,
      categoryId: params.categoryId,
      trackingType: params.trackingType,
      currentValue:
          params.trackingType == GoalTrackingType.progress ? normalizedInitial : 0,
      targetValue:
          params.trackingType == GoalTrackingType.progress ? params.targetValue : 1,
      unit: params.unit.trim(),
      stepPresets: cleanedPresets.isEmpty ? const [1, 5, 10] : cleanedPresets,
      status: isAlreadyCompleted ? GoalStatus.completed : GoalStatus.active,
      chainId: _uuid.v4(),
      chainOrder: 1,
      completedAt: isAlreadyCompleted ? now : null,
      createdAt: now,
      updatedAt: now,
    );

    await _repository.saveGoal(goal);
    return goal;
  }

  String? _cleanOptionalText(String? input) {
    final trimmed = input?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
