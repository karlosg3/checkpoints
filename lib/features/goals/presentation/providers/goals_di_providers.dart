import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/datasources/local_goals_datasource.dart';
import '../../data/repositories/goals_repository_impl.dart';
import '../../domain/repositories/goals_repository.dart';
import '../../domain/usecases/add_progress_usecase.dart';
import '../../domain/usecases/create_consequent_goal_usecase.dart';
import '../../domain/usecases/create_goal_usecase.dart';
import '../../domain/usecases/goal_management_usecases.dart';
import '../../domain/usecases/move_goal_scope_usecase.dart';
import '../../domain/usecases/toggle_goal_completion_usecase.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in ProviderScope.',
  );
});

final localGoalsDataSourceProvider = Provider<LocalGoalsDataSource>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return SharedPreferencesLocalGoalsDataSource(prefs);
});

final goalsRepositoryProvider = Provider<GoalsRepository>((ref) {
  final dataSource = ref.watch(localGoalsDataSourceProvider);
  return GoalsRepositoryImpl(dataSource);
});

final createGoalUseCaseProvider = Provider<CreateGoalUseCase>((ref) {
  return CreateGoalUseCase(ref.watch(goalsRepositoryProvider));
});

final addProgressUseCaseProvider = Provider<AddProgressUseCase>((ref) {
  return AddProgressUseCase(ref.watch(goalsRepositoryProvider));
});

final toggleGoalCompletionUseCaseProvider =
    Provider<ToggleGoalCompletionUseCase>((ref) {
  return ToggleGoalCompletionUseCase(ref.watch(goalsRepositoryProvider));
});

final createConsequentGoalUseCaseProvider =
    Provider<CreateConsequentGoalUseCase>((ref) {
  return CreateConsequentGoalUseCase(ref.watch(goalsRepositoryProvider));
});

final moveGoalScopeUseCaseProvider = Provider<MoveGoalScopeUseCase>((ref) {
  return MoveGoalScopeUseCase(ref.watch(goalsRepositoryProvider));
});

final updateGoalUseCaseProvider = Provider<UpdateGoalUseCase>((ref) {
  return UpdateGoalUseCase(ref.watch(goalsRepositoryProvider));
});

final deleteProgressEntryUseCaseProvider =
    Provider<DeleteProgressEntryUseCase>((ref) {
  return DeleteProgressEntryUseCase(ref.watch(goalsRepositoryProvider));
});

final getGoalChainUseCaseProvider = Provider<GetGoalChainUseCase>((ref) {
  return GetGoalChainUseCase(ref.watch(goalsRepositoryProvider));
});
