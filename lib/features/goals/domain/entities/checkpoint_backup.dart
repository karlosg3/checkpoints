import 'goal.dart';
import 'goal_category.dart';
import 'progress_entry.dart';

class CheckpointBackup {
  const CheckpointBackup({
    required this.schemaVersion,
    required this.exportedAt,
    required this.categories,
    required this.goals,
    required this.progressEntries,
  });

  static const int currentSchemaVersion = 1;

  final int schemaVersion;
  final DateTime exportedAt;
  final List<GoalCategory> categories;
  final List<Goal> goals;
  final List<ProgressEntry> progressEntries;
}
