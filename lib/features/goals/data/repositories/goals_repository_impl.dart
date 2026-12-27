import '../../../../core/constants/app_constants.dart';
import '../../domain/entities/checkpoint_backup.dart';
import '../../domain/entities/goal.dart';
import '../../domain/entities/goal_category.dart';
import '../../domain/entities/progress_entry.dart';
import '../../domain/repositories/goals_repository.dart';
import '../datasources/local_goals_datasource.dart';
import '../models/goal_category_model.dart';
import '../models/goal_model.dart';
import '../models/progress_entry_model.dart';

class GoalsRepositoryImpl implements GoalsRepository {
  GoalsRepositoryImpl(this._localDataSource);

  final LocalGoalsDataSource _localDataSource;

  @override
  Future<List<Goal>> getGoals() async {
    final models = await _localDataSource.readGoals();
    return models.map((m) => m.toEntity()).toList();
  }

  @override
  Future<Goal?> getGoalById(String goalId) async {
    final models = await _localDataSource.readGoals();
    final match = models.where((m) => m.id == goalId).firstOrNull;
    return match?.toEntity();
  }

  @override
  Future<void> saveGoal(Goal goal) async {
    final models = await _localDataSource.readGoals();
    final model = GoalModel.fromEntity(goal);
    final idx = models.indexWhere((m) => m.id == goal.id);
    if (idx >= 0) {
      models[idx] = model;
    } else {
      models.add(model);
    }
    await _localDataSource.writeGoals(models);
  }

  @override
  Future<void> deleteGoal(String goalId) async {
    final models = await _localDataSource.readGoals();
    models.removeWhere((m) => m.id == goalId);
    await _localDataSource.writeGoals(models);

    final entries = await _localDataSource.readProgressEntries();
    entries.removeWhere((e) => e.goalId == goalId);
    await _localDataSource.writeProgressEntries(entries);
  }

  @override
  Future<List<ProgressEntry>> getProgressEntries({String? goalId}) async {
    final models = await _localDataSource.readProgressEntries();
    final filtered = goalId == null
        ? models
        : models.where((m) => m.goalId == goalId).toList();
    filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return filtered.map((m) => m.toEntity()).toList();
  }

  @override
  Future<void> saveProgressEntry(ProgressEntry entry) async {
    final models = await _localDataSource.readProgressEntries();
    final model = ProgressEntryModel.fromEntity(entry);
    final idx = models.indexWhere((m) => m.id == entry.id);
    if (idx >= 0) {
      models[idx] = model;
    } else {
      models.add(model);
    }
    await _localDataSource.writeProgressEntries(models);
  }

  @override
  Future<void> deleteProgressEntry(String entryId) async {
    final models = await _localDataSource.readProgressEntries();
    models.removeWhere((m) => m.id == entryId);
    await _localDataSource.writeProgressEntries(models);
  }

  @override
  Future<List<GoalCategory>> getCategories() async {
    final models = await _localDataSource.readCategories();
    return models.map((m) => m.toEntity()).toList();
  }

  @override
  Future<void> saveCategory(GoalCategory category) async {
    final models = await _localDataSource.readCategories();
    final model = GoalCategoryModel.fromEntity(category);
    final idx = models.indexWhere((m) => m.id == category.id);
    if (idx >= 0) {
      models[idx] = model;
    } else {
      models.add(model);
    }
    await _localDataSource.writeCategories(models);
  }

  @override
  Future<void> deleteCategory(String categoryId) async {
    final models = await _localDataSource.readCategories();
    models.removeWhere((m) => m.id == categoryId && !m.isDefault);
    await _localDataSource.writeCategories(models);
  }

  @override
  Future<CheckpointBackup> createBackupSnapshot() async {
    final categories = await getCategories();
    final goals = await getGoals();
    final entries = await getProgressEntries();
    return CheckpointBackup(
      schemaVersion: CheckpointBackup.currentSchemaVersion,
      exportedAt: DateTime.now(),
      categories: categories,
      goals: goals,
      progressEntries: entries,
    );
  }

  @override
  Future<void> restoreBackupSnapshot(CheckpointBackup backup) async {
    final categoriesToSave = backup.categories.isEmpty
        ? AppConstants.defaultCategories
        : backup.categories;
    await _localDataSource.writeCategories(
      categoriesToSave.map(GoalCategoryModel.fromEntity).toList(),
    );
    await _localDataSource.writeGoals(
      backup.goals.map(GoalModel.fromEntity).toList(),
    );
    await _localDataSource.writeProgressEntries(
      backup.progressEntries.map(ProgressEntryModel.fromEntity).toList(),
    );
  }
}
