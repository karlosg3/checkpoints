import 'dart:convert';

import '../../domain/entities/checkpoint_backup.dart';
import 'goal_category_model.dart';
import 'goal_model.dart';
import 'progress_entry_model.dart';

class CheckpointBackupModel {
  const CheckpointBackupModel({
    required this.schemaVersion,
    required this.exportedAt,
    required this.categories,
    required this.goals,
    required this.progressEntries,
  });

  final int schemaVersion;
  final DateTime exportedAt;
  final List<GoalCategoryModel> categories;
  final List<GoalModel> goals;
  final List<ProgressEntryModel> progressEntries;

  factory CheckpointBackupModel.fromEntity(CheckpointBackup backup) {
    return CheckpointBackupModel(
      schemaVersion: backup.schemaVersion,
      exportedAt: backup.exportedAt,
      categories: backup.categories
          .map(GoalCategoryModel.fromEntity)
          .toList(growable: false),
      goals: backup.goals.map(GoalModel.fromEntity).toList(growable: false),
      progressEntries: backup.progressEntries
          .map(ProgressEntryModel.fromEntity)
          .toList(growable: false),
    );
  }

  CheckpointBackup toEntity() {
    return CheckpointBackup(
      schemaVersion: schemaVersion,
      exportedAt: exportedAt,
      categories: categories.map((e) => e.toEntity()).toList(growable: false),
      goals: goals.map((e) => e.toEntity()).toList(growable: false),
      progressEntries:
          progressEntries.map((e) => e.toEntity()).toList(growable: false),
    );
  }

  factory CheckpointBackupModel.fromJson(Map<String, dynamic> json) {
    final version = (json['schemaVersion'] as num?)?.toInt();
    if (version == null || version < 1) {
      throw const FormatException(
        'El respaldo JSON no contiene una versión de esquema válida.',
      );
    }

    final categoriesRaw = json['categories'] as List<dynamic>? ?? const [];
    final goalsRaw = json['goals'] as List<dynamic>? ?? const [];
    final entriesRaw = json['progressEntries'] as List<dynamic>? ?? const [];

    return CheckpointBackupModel(
      schemaVersion: version,
      exportedAt: json['exportedAt'] != null
          ? DateTime.parse(json['exportedAt'] as String)
          : DateTime.now(),
      categories: categoriesRaw
          .map((e) => GoalCategoryModel.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      goals: goalsRaw
          .map((e) => GoalModel.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      progressEntries: entriesRaw
          .map((e) => ProgressEntryModel.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'app': 'Checkpoints',
      'schemaVersion': schemaVersion,
      'exportedAt': exportedAt.toIso8601String(),
      'categories': categories.map((e) => e.toJson()).toList(growable: false),
      'goals': goals.map((e) => e.toJson()).toList(growable: false),
      'progressEntries':
          progressEntries.map((e) => e.toJson()).toList(growable: false),
    };
  }

  String toPrettyJsonString() {
    return const JsonEncoder.withIndent('  ').convert(toJson());
  }

  static CheckpointBackupModel fromJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'El respaldo debe ser un objeto JSON válido de Checkpoints.',
      );
    }
    return CheckpointBackupModel.fromJson(decoded);
  }
}
