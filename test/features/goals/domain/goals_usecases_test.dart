import 'package:checkpoints/core/constants/app_constants.dart';
import 'package:checkpoints/features/goals/data/datasources/local_goals_datasource.dart';
import 'package:checkpoints/features/goals/data/models/checkpoint_backup_model.dart';
import 'package:checkpoints/features/goals/data/repositories/goals_repository_impl.dart';
import 'package:checkpoints/features/goals/domain/entities/goal_enums.dart';
import 'package:checkpoints/features/goals/domain/usecases/add_progress_usecase.dart';
import 'package:checkpoints/features/goals/domain/usecases/create_consequent_goal_usecase.dart';
import 'package:checkpoints/features/goals/domain/usecases/create_goal_usecase.dart';
import 'package:checkpoints/features/goals/domain/usecases/goal_management_usecases.dart';
import 'package:checkpoints/features/goals/domain/usecases/move_goal_scope_usecase.dart';
import 'package:checkpoints/features/goals/domain/usecases/toggle_goal_completion_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late GoalsRepositoryImpl repository;
  late CreateGoalUseCase createGoal;
  late AddProgressUseCase addProgress;
  late ToggleGoalCompletionUseCase toggleComplete;
  late CreateConsequentGoalUseCase createConsequent;
  late MoveGoalScopeUseCase moveScope;
  late GetGoalChainUseCase getChain;
  late DeleteProgressEntryUseCase deleteEntry;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    repository = GoalsRepositoryImpl(
      SharedPreferencesLocalGoalsDataSource(prefs),
    );
    createGoal = CreateGoalUseCase(repository);
    addProgress = AddProgressUseCase(repository);
    toggleComplete = ToggleGoalCompletionUseCase(repository);
    createConsequent = CreateConsequentGoalUseCase(repository);
    moveScope = MoveGoalScopeUseCase(repository);
    getChain = GetGoalChainUseCase(repository);
    deleteEntry = DeleteProgressEntryUseCase(repository);
  });

  test('seeds all 6 requested default achievement categories', () async {
    final categories = await repository.getCategories();
    final names = categories.map((c) => c.name).toList();

    expect(categories.length, 6);
    expect(
      names,
      containsAll([
        'Personal',
        'Logros Físicos',
        'Económicos',
        'Del Carro',
        'Relaciones',
        'Plenitud Psicológica',
      ]),
    );
  });

  test('creates progress goal, adds incremental progress, and auto-completes',
      () async {
    final goal = await createGoal(
      const CreateGoalParams(
        title: 'Correr 50 km en enero',
        year: AppConstants.targetYear,
        scope: GoalScope.month,
        month: 1,
        categoryId: 'physical',
        trackingType: GoalTrackingType.progress,
        targetValue: 50,
        unit: 'km',
        stepPresets: [5, 10],
      ),
    );

    expect(goal.currentValue, 0);
    expect(goal.isCompleted, isFalse);

    final firstStep = await addProgress(
      goalId: goal.id,
      delta: 20,
      note: 'Primera semana',
    );
    expect(firstStep.goal.currentValue, 20);
    expect(firstStep.goal.progressRatio, closeTo(0.4, 0.001));
    expect(firstStep.justCompleted, isFalse);

    final secondStep = await addProgress(
      goalId: goal.id,
      delta: 30,
      note: 'Cierre de mes',
    );
    expect(secondStep.goal.currentValue, 50);
    expect(secondStep.goal.isCompleted, isTrue);
    expect(secondStep.justCompleted, isTrue);
    expect(secondStep.goal.completedAt, isNotNull);

    // Undo last entry reverts completion cleanly
    final afterUndo = await deleteEntry(
      goalId: goal.id,
      entryId: secondStep.entry.id,
    );
    expect(afterUndo?.currentValue, 20);
    expect(afterUndo?.isCompleted, isFalse);
  });

  test('chains multiple consequent checkpoints preserving chainId and order',
      () async {
    final cp1 = await createGoal(
      const CreateGoalParams(
        title: 'Servicio mayor del carro',
        year: 2027,
        scope: GoalScope.month,
        month: 2,
        categoryId: 'car',
        trackingType: GoalTrackingType.direct,
      ),
    );

    final completed = await toggleComplete(cp1.id);
    expect(completed.justCompleted, isTrue);
    expect(completed.goal.isCompleted, isTrue);

    final cp2 = await createConsequent(
      CreateConsequentGoalParams(
        parentGoalId: cp1.id,
        title: 'Cambiar las 4 llantas',
        scope: GoalScope.month,
        month: 4,
        trackingType: GoalTrackingType.progress,
        targetValue: 4,
        unit: 'llantas',
      ),
    );

    final cp3 = await createConsequent(
      CreateConsequentGoalParams(
        parentGoalId: cp2.id,
        title: 'Viaje en carretera sin contratiempos',
        scope: GoalScope.undated,
        trackingType: GoalTrackingType.direct,
      ),
    );

    expect(cp2.chainId, cp1.chainId);
    expect(cp2.previousGoalId, cp1.id);
    expect(cp2.chainOrder, 2);
    expect(cp2.categoryId, 'car');

    expect(cp3.chainId, cp1.chainId);
    expect(cp3.previousGoalId, cp2.id);
    expect(cp3.chainOrder, 3);

    final chain = await getChain(cp1.chainId);
    expect(chain.map((g) => g.chainOrder).toList(), [1, 2, 3]);
    expect(chain.map((g) => g.id).toList(), [cp1.id, cp2.id, cp3.id]);
  });

  test('moves undated goal to a specific month and exports/restores JSON',
      () async {
    final goal = await createGoal(
      const CreateGoalParams(
        title: 'Ahorrar fondo de emergencia',
        year: 2027,
        scope: GoalScope.undated,
        categoryId: 'economic',
        trackingType: GoalTrackingType.progress,
        targetValue: 30000,
        unit: 'MXN',
      ),
    );

    final promoted = await moveScope(
      goalId: goal.id,
      targetScope: GoalScope.month,
      targetMonth: 6,
    );
    expect(promoted.scope, GoalScope.month);
    expect(promoted.month, 6);

    await addProgress(goalId: goal.id, delta: 5000, note: 'Quincena 1');

    final snapshot = await repository.createBackupSnapshot();
    final jsonString =
        CheckpointBackupModel.fromEntity(snapshot).toPrettyJsonString();

    // Clear repository and restore from JSON backup
    await repository.deleteGoal(goal.id);
    expect(await repository.getGoals(), isEmpty);

    final parsed = CheckpointBackupModel.fromJsonString(jsonString).toEntity();
    await repository.restoreBackupSnapshot(parsed);

    final restoredGoals = await repository.getGoals();
    final restoredEntries = await repository.getProgressEntries(goalId: goal.id);
    expect(restoredGoals.length, 1);
    expect(restoredGoals.first.currentValue, 5000);
    expect(restoredGoals.first.month, 6);
    expect(restoredEntries.length, 1);
    expect(restoredEntries.first.note, 'Quincena 1');
  });

  test('validates empty titles, invalid month, and non-positive targets', () {
    expect(
      () => createGoal(
        const CreateGoalParams(
          title: '   ',
          year: 2027,
          scope: GoalScope.undated,
          categoryId: 'personal',
          trackingType: GoalTrackingType.direct,
        ),
      ),
      throwsArgumentError,
    );

    expect(
      () => createGoal(
        const CreateGoalParams(
          title: 'Meta sin mes',
          year: 2027,
          scope: GoalScope.month,
          month: 13,
          categoryId: 'personal',
          trackingType: GoalTrackingType.direct,
        ),
      ),
      throwsArgumentError,
    );

    expect(
      () => createGoal(
        const CreateGoalParams(
          title: 'Meta con objetivo inválido',
          year: 2027,
          scope: GoalScope.undated,
          categoryId: 'personal',
          trackingType: GoalTrackingType.progress,
          targetValue: 0,
        ),
      ),
      throwsArgumentError,
    );
  });
}
