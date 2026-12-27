import 'goal_enums.dart';

class Goal {
  const Goal({
    required this.id,
    required this.title,
    required this.year,
    required this.scope,
    required this.categoryId,
    required this.trackingType,
    required this.status,
    required this.chainId,
    required this.chainOrder,
    required this.createdAt,
    required this.updatedAt,
    this.description,
    this.month,
    this.currentValue = 0,
    this.targetValue = 1,
    this.unit = '',
    this.stepPresets = const [1, 5, 10],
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

  bool get isCompleted => status == GoalStatus.completed;
  bool get isProgressBased => trackingType == GoalTrackingType.progress;
  bool get isConsequent => previousGoalId != null || chainOrder > 1;

  /// Clamped progress ratio in `[0.0, 1.0]` for progress bars and rings.
  double get progressRatio {
    if (!isProgressBased) {
      return isCompleted ? 1.0 : 0.0;
    }
    if (targetValue <= 0) return isCompleted ? 1.0 : 0.0;
    return (currentValue / targetValue).clamp(0.0, 1.0);
  }

  /// Unclamped percentage (can exceed 100% if user surpasses the target).
  double get rawProgressPercent {
    if (!isProgressBased) {
      return isCompleted ? 100.0 : 0.0;
    }
    if (targetValue <= 0) return isCompleted ? 100.0 : 0.0;
    return (currentValue / targetValue) * 100.0;
  }

  double get remainingValue {
    if (!isProgressBased) return isCompleted ? 0 : 1;
    final diff = targetValue - currentValue;
    return diff > 0 ? diff : 0;
  }

  Goal copyWith({
    String? id,
    String? title,
    String? description,
    bool clearDescription = false,
    int? year,
    GoalScope? scope,
    int? month,
    bool clearMonth = false,
    String? categoryId,
    GoalTrackingType? trackingType,
    double? currentValue,
    double? targetValue,
    String? unit,
    List<double>? stepPresets,
    GoalStatus? status,
    String? chainId,
    int? chainOrder,
    String? previousGoalId,
    bool clearPreviousGoalId = false,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Goal(
      id: id ?? this.id,
      title: title ?? this.title,
      description: clearDescription ? null : (description ?? this.description),
      year: year ?? this.year,
      scope: scope ?? this.scope,
      month: clearMonth ? null : (month ?? this.month),
      categoryId: categoryId ?? this.categoryId,
      trackingType: trackingType ?? this.trackingType,
      currentValue: currentValue ?? this.currentValue,
      targetValue: targetValue ?? this.targetValue,
      unit: unit ?? this.unit,
      stepPresets: stepPresets ?? this.stepPresets,
      status: status ?? this.status,
      chainId: chainId ?? this.chainId,
      chainOrder: chainOrder ?? this.chainOrder,
      previousGoalId:
          clearPreviousGoalId ? null : (previousGoalId ?? this.previousGoalId),
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Goal &&
        other.id == id &&
        other.title == title &&
        other.description == description &&
        other.year == year &&
        other.scope == scope &&
        other.month == month &&
        other.categoryId == categoryId &&
        other.trackingType == trackingType &&
        other.currentValue == currentValue &&
        other.targetValue == targetValue &&
        other.unit == unit &&
        other.status == status &&
        other.chainId == chainId &&
        other.chainOrder == chainOrder &&
        other.previousGoalId == previousGoalId &&
        other.completedAt == completedAt &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt &&
        _listEquals(other.stepPresets, stepPresets);
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        description,
        year,
        scope,
        month,
        categoryId,
        trackingType,
        currentValue,
        targetValue,
        unit,
        status,
        chainId,
        chainOrder,
        previousGoalId,
        completedAt,
        createdAt,
        updatedAt,
        Object.hashAll(stepPresets),
      );

  static bool _listEquals(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
