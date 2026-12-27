import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_constants.dart';
import '../models/goal_category_model.dart';
import '../models/goal_model.dart';
import '../models/progress_entry_model.dart';

abstract interface class LocalGoalsDataSource {
  Future<List<GoalModel>> readGoals();
  Future<void> writeGoals(List<GoalModel> goals);

  Future<List<ProgressEntryModel>> readProgressEntries();
  Future<void> writeProgressEntries(List<ProgressEntryModel> entries);

  Future<List<GoalCategoryModel>> readCategories();
  Future<void> writeCategories(List<GoalCategoryModel> categories);
}

class SharedPreferencesLocalGoalsDataSource implements LocalGoalsDataSource {
  SharedPreferencesLocalGoalsDataSource(this._prefs);

  static const String _goalsKey = 'checkpoints_goals_v1';
  static const String _entriesKey = 'checkpoints_progress_entries_v1';
  static const String _categoriesKey = 'checkpoints_categories_v1';

  final SharedPreferences _prefs;

  @override
  Future<List<GoalModel>> readGoals() async {
    final raw = _prefs.getString(_goalsKey);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => GoalModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> writeGoals(List<GoalModel> goals) async {
    final encoded = jsonEncode(goals.map((e) => e.toJson()).toList());
    await _prefs.setString(_goalsKey, encoded);
  }

  @override
  Future<List<ProgressEntryModel>> readProgressEntries() async {
    final raw = _prefs.getString(_entriesKey);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => ProgressEntryModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> writeProgressEntries(List<ProgressEntryModel> entries) async {
    final encoded = jsonEncode(entries.map((e) => e.toJson()).toList());
    await _prefs.setString(_entriesKey, encoded);
  }

  @override
  Future<List<GoalCategoryModel>> readCategories() async {
    final raw = _prefs.getString(_categoriesKey);
    if (raw == null || raw.isEmpty) {
      final defaults = AppConstants.defaultCategories
          .map(GoalCategoryModel.fromEntity)
          .toList();
      await writeCategories(defaults);
      return defaults;
    }
    final list = jsonDecode(raw) as List<dynamic>;
    final parsed = list
        .map((e) => GoalCategoryModel.fromJson(e as Map<String, dynamic>))
        .toList();
    if (parsed.isEmpty) {
      final defaults = AppConstants.defaultCategories
          .map(GoalCategoryModel.fromEntity)
          .toList();
      await writeCategories(defaults);
      return defaults;
    }
    return parsed;
  }

  @override
  Future<void> writeCategories(List<GoalCategoryModel> categories) async {
    final encoded = jsonEncode(categories.map((e) => e.toJson()).toList());
    await _prefs.setString(_categoriesKey, encoded);
  }
}
