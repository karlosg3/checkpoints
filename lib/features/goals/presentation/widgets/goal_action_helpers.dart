import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/goal.dart';
import '../providers/goals_state_provider.dart';
import 'checkpoint_completed_dialog.dart';
import 'create_goal_sheet.dart';
import 'quick_progress_sheet.dart';

class GoalActionHelpers {
  GoalActionHelpers._();

  static Future<void> handleToggleComplete({
    required BuildContext context,
    required WidgetRef ref,
    required Goal goal,
  }) async {
    final result = await ref
        .read(checkpointsProvider.notifier)
        .toggleGoalCompletion(goal.id);

    if (!context.mounted) return;
    if (result.justCompleted) {
      await _promptConsequent(context, result.goal);
    }
  }

  static Future<void> handleQuickProgress({
    required BuildContext context,
    required WidgetRef ref,
    required Goal goal,
    required double delta,
    String? note,
  }) async {
    final result = await ref.read(checkpointsProvider.notifier).addProgress(
          goalId: goal.id,
          delta: delta,
          note: note,
        );

    if (!context.mounted) return;
    if (result.justCompleted) {
      await _promptConsequent(context, result.goal);
    }
  }

  static Future<void> handleCustomProgressSheet({
    required BuildContext context,
    required WidgetRef ref,
    required Goal goal,
  }) async {
    final input = await showQuickProgressSheet(context: context, goal: goal);
    if (input == null || !context.mounted) return;
    await handleQuickProgress(
      context: context,
      ref: ref,
      goal: goal,
      delta: input.delta,
      note: input.note,
    );
  }

  static Future<void> _promptConsequent(
    BuildContext context,
    Goal completedGoal,
  ) async {
    final wantsConsequent = await showCheckpointCompletedDialog(
      context: context,
      completedGoal: completedGoal,
    );
    if (wantsConsequent && context.mounted) {
      await showCreateGoalSheet(
        context: context,
        parentGoalForConsequent: completedGoal,
      );
    }
  }
}
