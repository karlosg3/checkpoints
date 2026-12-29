import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/motion/checkpoints_arrow_widgets.dart';
import '../../../../core/motion/checkpoints_page_route.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/blueprint_background.dart';
import '../../../widgets/presentation/providers/home_widget_providers.dart';
import '../../domain/entities/goal.dart';
import '../../domain/entities/goal_enums.dart';
import '../providers/goals_state_provider.dart';
import '../widgets/category_badge.dart';
import '../widgets/chain_timeline_widget.dart';
import '../widgets/create_goal_sheet.dart';
import '../widgets/goal_action_helpers.dart';

class GoalDetailScreen extends ConsumerWidget {
  const GoalDetailScreen({
    super.key,
    required this.goalId,
  });

  final String goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(checkpointsProvider);
    final pinnedGoalId = ref.watch(pinnedWidgetGoalIdProvider);

    return BlueprintBackground(
      child: asyncState.when(
        loading: () => const Scaffold(
          body: Center(child: CheckpointsArrowSpinner()),
        ),
        error: (err, _) => Scaffold(
          appBar: AppBar(),
          body: Center(child: Text('Error al cargar la meta: $err')),
        ),
        data: (state) {
          final goal = state.goalById(goalId);
          if (goal == null) {
            return Scaffold(
              appBar: AppBar(title: const Text('Checkpoint')),
              body: const Center(child: Text('Esta meta ya no existe.')),
            );
          }

          final isPinned = pinnedGoalId == goal.id;
          final category = state.categoryById(goal.categoryId);
          final chain = state.chainFor(goal.chainId);
          final entries = state.entriesForGoal(goal.id);
          final theme = Theme.of(context);
          final colors = theme.colorScheme;
          final categoryColor = Color(category.colorValue);

          final scopeLabel = switch (goal.scope) {
            GoalScope.year => 'Meta del Año ${goal.year}',
            GoalScope.month =>
              '${AppConstants.monthName(goal.month ?? 1)} ${goal.year}',
            GoalScope.undated => 'Sin fecha · ${goal.year}',
          };

          return Scaffold(
          appBar: AppBar(
            title: Text('Checkpoint #${goal.chainOrder}'),
            actions: [
              IconButton(
                tooltip: isPinned
                    ? 'Fijada en widget (agregar widget)'
                    : 'Pinnear meta en widget',
                icon: Icon(
                  isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                  color: isPinned ? colors.primary : null,
                ),
                onPressed: () => pinGoalAndCreateWidget(
                  context: context,
                  ref: ref,
                  goal: goal,
                ),
              ),
              IconButton(
                tooltip: 'Editar meta',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () {
                  showCreateGoalSheet(context: context, editingGoal: goal);
                },
              ),
              IconButton(
                tooltip: 'Eliminar meta',
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () => _confirmDelete(context, ref, goal),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          CategoryBadge(category: category),
                          ActionChip(
                            avatar: const Icon(
                              Icons.calendar_today_outlined,
                              size: 14,
                            ),
                            label: Text(scopeLabel),
                            onPressed: () => _showMoveScopeSheet(
                              context,
                              ref,
                              goal,
                            ),
                          ),
                          ActionChip(
                            avatar: Icon(
                              isPinned
                                  ? Icons.push_pin_rounded
                                  : Icons.push_pin_outlined,
                              size: 15,
                              color: isPinned ? colors.primary : null,
                            ),
                            label: Text(
                              isPinned ? 'Fijada en widget' : 'Pinnear meta',
                            ),
                            onPressed: () => pinGoalAndCreateWidget(
                              context: context,
                              ref: ref,
                              goal: goal,
                            ),
                          ),
                          if (goal.isCompleted)
                            Chip(
                              avatar: Icon(
                                Icons.check_circle_rounded,
                                size: 16,
                                color: colors.primary,
                              ),
                              label: const Text('Lograda'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        goal.title,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                      if (goal.description != null &&
                          goal.description!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          goal.description!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurface.withValues(alpha: 0.76),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      if (goal.isProgressBased) ...[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    AppFormatters.formatMetricWithUnit(
                                      goal.currentValue,
                                      goal.unit,
                                    ),
                                    style:
                                        theme.textTheme.headlineMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    'de ${AppFormatters.formatMetricWithUnit(goal.targetValue, goal.unit)}',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: colors.onSurface
                                          .withValues(alpha: 0.65),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            CheckpointsOrbitProgress(
                              progress: goal.progressRatio,
                              accentColor: goal.isCompleted
                                  ? colors.primary
                                  : categoryColor,
                              size: 82,
                              centerLabel: AppFormatters.formatPercent(
                                goal.rawProgressPercent,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        CheckpointsArrowProgressBar(
                          progress: goal.progressRatio,
                          accentColor:
                              goal.isCompleted ? colors.primary : categoryColor,
                          height: 11,
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final step in goal.stepPresets)
                              FilledButton.tonal(
                                onPressed: () =>
                                    GoalActionHelpers.handleQuickProgress(
                                  context: context,
                                  ref: ref,
                                  goal: goal,
                                  delta: step,
                                ),
                                child: Text(
                                  '+${AppFormatters.formatMetric(step)}',
                                ),
                              ),
                            FilledButton.icon(
                              onPressed: () =>
                                  GoalActionHelpers.handleCustomProgressSheet(
                                context: context,
                                ref: ref,
                                goal: goal,
                              ),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('Registrar avance'),
                            ),
                          ],
                        ),
                      ] else ...[
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: FilledButton.icon(
                            onPressed: () =>
                                GoalActionHelpers.handleToggleComplete(
                              context: context,
                              ref: ref,
                              goal: goal,
                            ),
                            icon: Icon(
                              goal.isCompleted
                                  ? Icons.replay_rounded
                                  : Icons.north_east_rounded,
                            ),
                            label: Text(
                              goal.isCompleted
                                  ? 'Marcar como activa de nuevo'
                                  : 'Completar Checkpoint',
                            ),
                          ),
                        ),
                      ],
                      if (goal.completedAt != null) ...[
                        const SizedBox(height: 14),
                        Text(
                          'Logrado el ${AppFormatters.formatDateTime(goal.completedAt!)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ChainTimelineWidget(
                chain: chain,
                currentGoalId: goal.id,
                onSelectGoal: (selected) {
                  Navigator.of(context).pushReplacement(
                    checkpointsArrowRoute<void>(
                      builder: (_) => GoalDetailScreen(goalId: selected.id),
                    ),
                  );
                },
                onAddConsequent: () async {
                  final created = await showCreateGoalSheet(
                    context: context,
                    parentGoalForConsequent: goal,
                  );
                  if (created != null && context.mounted) {
                    Navigator.of(context).pushReplacement(
                      checkpointsArrowRoute<void>(
                        builder: (_) => GoalDetailScreen(goalId: created.id),
                      ),
                    );
                  }
                },
              ),
              if (goal.isProgressBased) ...[
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.history_rounded, size: 18),
                            const SizedBox(width: 8),
                            Text(
                              'Historial de progreso',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${entries.length} registros',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurface.withValues(alpha: 0.65),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (entries.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              'Aún no has sumado avances. Usa los botones rápidos arriba para registrar tu primer paso.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurface.withValues(alpha: 0.65),
                              ),
                            ),
                          )
                        else
                          for (final entry in entries) ...[
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                radius: 18,
                                backgroundColor: (entry.delta >= 0
                                        ? colors.primary
                                        : colors.error)
                                    .withValues(alpha: 0.14),
                                child: Icon(
                                  entry.delta >= 0
                                      ? Icons.north_east_rounded
                                      : Icons.south_east_rounded,
                                  size: 16,
                                  color: entry.delta >= 0
                                      ? colors.primary
                                      : colors.error,
                                ),
                              ),
                              title: Text(
                                '${entry.delta >= 0 ? '+' : ''}${AppFormatters.formatMetricWithUnit(entry.delta, goal.unit)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              subtitle: Text(
                                entry.note != null
                                    ? '${entry.note!} · ${AppFormatters.formatDateTime(entry.createdAt)}'
                                    : AppFormatters.formatDateTime(
                                        entry.createdAt,
                                      ),
                                style: theme.textTheme.bodySmall,
                              ),
                              trailing: IconButton(
                                tooltip: 'Deshacer aporte',
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  ref
                                      .read(checkpointsProvider.notifier)
                                      .deleteProgressEntry(
                                        goalId: goal.id,
                                        entryId: entry.id,
                                      );
                                },
                              ),
                            ),
                            if (entry != entries.last)
                              const Divider(height: 1),
                          ],
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
        },
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Goal goal,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Eliminar Checkpoint?'),
        content: Text(
          'Se eliminará "${goal.title}" y su historial de progreso de forma permanente.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await ref.read(checkpointsProvider.notifier).deleteGoal(goal.id);
      if (context.mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _showMoveScopeSheet(
    BuildContext context,
    WidgetRef ref,
    Goal goal,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mover horizonte en ${goal.year}',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.flag_rounded),
                  title: const Text('Establecer como Meta del Año'),
                  onTap: () async {
                    await ref.read(checkpointsProvider.notifier).moveGoalScope(
                          goalId: goal.id,
                          targetScope: GoalScope.year,
                        );
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.all_inclusive_rounded),
                  title: const Text('Mover a Sin Fecha'),
                  onTap: () async {
                    await ref.read(checkpointsProvider.notifier).moveGoalScope(
                          goalId: goal.id,
                          targetScope: GoalScope.undated,
                        );
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Asignar a un mes de ${goal.year}',
                    style: Theme.of(ctx).textTheme.labelLarge,
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var m = 1; m <= 12; m++)
                      ChoiceChip(
                        selected:
                            goal.scope == GoalScope.month && goal.month == m,
                        label: Text(AppConstants.shortMonthName(m)),
                        onSelected: (_) async {
                          await ref
                              .read(checkpointsProvider.notifier)
                              .moveGoalScope(
                                goalId: goal.id,
                                targetScope: GoalScope.month,
                                targetMonth: m,
                              );
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
