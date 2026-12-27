import '../../domain/entities/goal.dart';
import '../../domain/entities/goal_enums.dart';

class GoalModel {
  const GoalModel({
    required this.id,
    required this.title,
    required this.year,
    required this.scope,
    required this.categoryId,
    required this.trackingType,
    required this.currentValue,
    required this.targetValue,
    required this.unit,
    required this.stepPresets,
    required this.status,
    required this.chainId,
    required this.chainOrder,
    required this.createdAt,
    required this.updatedAt,
    this.description,
    this.month,
    this.previousGoalId,
    this.completedAt,
  });

  final String id;
  final String title;
  final String? description;
  final int year;
  final GoalScope scope;
  final int? month;
  final String categoryId;
  final GoalTrackingType trackingType;
  final double currentValue;
  final double targetValue;
  final String unit;
  final List<double> stepPresets;
  final GoalStatus status;
  final String chainId;
  final int chainOrder;
  final String? previousGoalId;
  final DateTime? completedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory GoalModel.fromEntity(Goal entity) {
    return GoalModel(
      id: entity.id,
      title: entity.title,
      description: entity.description,
      year: entity.year,
      scope: entity.scope,
      month: entity.month,
      categoryId: entity.categoryId,
      trackingType: entity.trackingType,
      currentValue: entity.currentValue,
      targetValue: entity.targetValue,
      unit: entity.unit,
      stepPresets: entity.stepPresets,
      status: entity.status,
      chainId: entity.chainId,
      chainOrder: entity.chainOrder,
      previousGoalId: entity.previousGoalId,
      completedAt: entity.completedAt,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }

  Goal toEntity() {
    return Goal(
      id: id,
      title: title,
      description: description,
      year: year,
      scope: scope,
      month: month,
      categoryId: categoryId,
      trackingType: trackingType,
      currentValue: currentValue,
      targetValue: targetValue,
      unit: unit,
      stepPresets: stepPresets,
      status: status,
      chainId: chainId,
      chainOrder: chainOrder,
      previousGoalId: previousGoalId,
      completedAt: completedAt,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  factory GoalModel.fromJson(Map<String, dynamic> json) {
    final presetsRaw = json['stepPresets'] as List<dynamic>?;
    final presets = presetsRaw == null
        ? const <double>[1, 5, 10]
        : presetsRaw.map((e) => (e as num).toDouble()).toList();

    return GoalModel(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      year: (json['year'] as num?)?.toInt() ?? 2027,
      scope: GoalScope.values.byName(json['scope'] as String),
      month: (json['month'] as num?)?.toInt(),
      categoryId: json['categoryId'] as String,
      trackingType:
          GoalTrackingType.values.byName(json['trackingType'] as String),
      currentValue: (json['currentValue'] as num?)?.toDouble() ?? 0,
      targetValue: (json['targetValue'] as num?)?.toDouble() ?? 1,
      unit: json['unit'] as String? ?? '',
      stepPresets: presets,
      status: GoalStatus.values.byName(json['status'] as String),
      chainId: json['chainId'] as String? ?? json['id'] as String,
      chainOrder: (json['chainOrder'] as num?)?.toInt() ?? 1,
      previousGoalId: json['previousGoalId'] as String?,
      completedAt: json['completedAt'] != null
          ? DateTime.parse(json['completedAt'] as String)
          : null,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'year': year,
      'scope': scope.name,
      'month': month,
      'categoryId': categoryId,
      'trackingType': trackingType.name,
      'currentValue': currentValue,
      'targetValue': targetValue,
      'unit': unit,
      'stepPresets': stepPresets,
      'status': status.name,
      'chainId': chainId,
      'chainOrder': chainOrder,
      'previousGoalId': previousGoalId,
      'completedAt': completedAt?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}
