import '../entities/checkpoint_backup.dart';
import '../entities/goal.dart';
import '../entities/goal_category.dart';
import '../entities/progress_entry.dart';

abstract interface class GoalsRepository {
  Future<List<Goal>> getGoals();
  Future<Goal?> getGoalById(String goalId);
  Future<void> saveGoal(Goal goal);
  Future<void> deleteGoal(String goalId);

  Future<List<ProgressEntry>> getProgressEntries({String? goalId});
  Future<void> saveProgressEntry(ProgressEntry entry);
  Future<void> deleteProgressEntry(String entryId);

  Future<List<GoalCategory>> getCategories();
  Future<void> saveCategory(GoalCategory category);
  Future<void> deleteCategory(String categoryId);

  Future<CheckpointBackup> createBackupSnapshot();
  Future<void> restoreBackupSnapshot(CheckpointBackup backup);
}
