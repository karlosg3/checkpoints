import '../../domain/entities/progress_entry.dart';

class ProgressEntryModel {
  const ProgressEntryModel({
    required this.id,
    required this.goalId,
    required this.delta,
    required this.createdAt,
    this.note,
  });

  final String id;
  final String goalId;
  final double delta;
  final String? note;
  final DateTime createdAt;

  factory ProgressEntryModel.fromEntity(ProgressEntry entity) {
    return ProgressEntryModel(
      id: entity.id,
      goalId: entity.goalId,
      delta: entity.delta,
      note: entity.note,
      createdAt: entity.createdAt,
    );
  }

  ProgressEntry toEntity() {
    return ProgressEntry(
      id: id,
      goalId: goalId,
      delta: delta,
      note: note,
      createdAt: createdAt,
    );
  }

  factory ProgressEntryModel.fromJson(Map<String, dynamic> json) {
    return ProgressEntryModel(
      id: json['id'] as String,
      goalId: json['goalId'] as String,
      delta: (json['delta'] as num).toDouble(),
      note: json['note'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'goalId': goalId,
      'delta': delta,
      'note': note,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
