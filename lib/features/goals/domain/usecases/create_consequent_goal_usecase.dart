import 'package:uuid/uuid.dart';

import '../entities/goal.dart';
import '../entities/goal_enums.dart';
import '../repositories/goals_repository.dart';

class CreateConsequentGoalParams {
  const CreateConsequentGoalParams({
    required this.parentGoalId,
    required this.title,
    required this.scope,
    required this.trackingType,
    this.description,
    this.month,
    this.categoryId,
    this.targetValue = 1,
    this.unit = '',
    this.stepPresets = const [1, 5, 10],
  });

  final String parentGoalId;
  final String title;
  final String? description;
  final GoalScope scope;
  final int? month;
  final String? categoryId;
  final GoalTrackingType trackingType;
  final double targetValue;
  final String unit;
  final List<double> stepPresets;
}

class CreateConsequentGoalUseCase {
  CreateConsequentGoalUseCase(this._repository, {Uuid? uuid})
      : _uuid = uuid ?? const Uuid();

  final GoalsRepository _repository;
  final Uuid _uuid;

  Future<Goal> call(CreateConsequentGoalParams params) async {
    final parent = await _repository.getGoalById(params.parentGoalId);
    if (parent == null) {
      throw StateError('No se encontró el checkpoint padre.');
    }

    final trimmedTitle = params.title.trim();
    if (trimmedTitle.isEmpty) {
      throw ArgumentError(
        'El título del checkpoint consecuente no puede estar vacío.',
      );
    }

    if (params.scope == GoalScope.month) {
      final month = params.month;
      if (month == null || month < 1 || month > 12) {
        throw ArgumentError('Selecciona un mes válido (1 a 12).');
      }
    }

    if (params.trackingType == GoalTrackingType.progress &&
        params.targetValue <= 0) {
      throw ArgumentError(
        'El objetivo de un checkpoint por progreso debe ser mayor a 0.',
      );
    }

    final allGoals = await _repository.getGoals();
    final chainGoals =
        allGoals.where((g) => g.chainId == parent.chainId).toList();
    final maxOrder = chainGoals.fold<int>(
      parent.chainOrder,
      (prev, g) => g.chainOrder > prev ? g.chainOrder : prev,
    );

    final cleanedPresets = params.stepPresets
        .where((v) => v > 0)
        .toSet()
        .toList()
      ..sort();

    final now = DateTime.now();
    final cleanedDesc = params.description?.trim();
    final consequent = Goal(
      id: _uuid.v4(),
      title: trimmedTitle,
      description:
          (cleanedDesc == null || cleanedDesc.isEmpty) ? null : cleanedDesc,
      year: parent.year,
      scope: params.scope,
      month: params.scope == GoalScope.month ? params.month : null,
      categoryId: params.categoryId ?? parent.categoryId,
      trackingType: params.trackingType,
      currentValue: 0,
      targetValue:
          params.trackingType == GoalTrackingType.progress ? params.targetValue : 1,
      unit: params.unit.trim(),
      stepPresets: cleanedPresets.isEmpty ? const [1, 5, 10] : cleanedPresets,
      status: GoalStatus.active,
      chainId: parent.chainId,
      chainOrder: maxOrder + 1,
      previousGoalId: parent.id,
      createdAt: now,
      updatedAt: now,
    );

    await _repository.saveGoal(consequent);
    return consequent;
  }
}
