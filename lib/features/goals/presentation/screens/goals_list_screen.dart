import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/motion/checkpoints_arrow_widgets.dart';
import '../../../../core/motion/checkpoints_page_route.dart';
import '../../../widgets/presentation/providers/home_widget_providers.dart';
import '../../domain/entities/goal.dart';
import '../../domain/entities/goal_enums.dart';
import '../providers/goals_state_provider.dart';
import '../widgets/create_goal_sheet.dart';
import '../widgets/goal_action_helpers.dart';
import '../widgets/goal_card.dart';
import 'goal_detail_screen.dart';

enum GoalsListFilter {
  all,
  monthly,
  undated,
}

enum GoalStatusFilter {
  all,
  active,
  completed,
}

class GoalsListFilterNotifier extends Notifier<GoalsListFilter> {
  @override
  GoalsListFilter build() => GoalsListFilter.all;

  void select(GoalsListFilter filter) => state = filter;
}

final goalsListFilterProvider =
    NotifierProvider<GoalsListFilterNotifier, GoalsListFilter>(
  GoalsListFilterNotifier.new,
);

class GoalStatusFilterNotifier extends Notifier<GoalStatusFilter> {
  @override
  GoalStatusFilter build() => GoalStatusFilter.all;

  void select(GoalStatusFilter filter) => state = filter;
}

final goalStatusFilterProvider =
    NotifierProvider<GoalStatusFilterNotifier, GoalStatusFilter>(
  GoalStatusFilterNotifier.new,
);

/// Dedicated standalone list screen for managing all 2027 goals
/// (All / Monthly Ene-Dic / Undated), filterable by category and status.
class GoalsListScreen extends ConsumerWidget {
  const GoalsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(checkpointsProvider);
    final pinnedGoalId = ref.watch(pinnedWidgetGoalIdProvider);
    final scopeFilter = ref.watch(goalsListFilterProvider);
    final statusFilter = ref.watch(goalStatusFilterProvider);
    final selectedMonth = ref.watch(selectedMonthProvider);
    final selectedCategoryId = ref.watch(monthlyCategoryFilterProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('Metas ${AppConstants.targetYear}'),
        actions: [
          PopupMenuButton<GoalStatusFilter>(
            tooltip: 'Filtrar por estado',
            icon: Icon(
              statusFilter == GoalStatusFilter.all
                  ? Icons.filter_list_rounded
                  : Icons.filter_list_alt,
              color: statusFilter == GoalStatusFilter.all
                  ? null
                  : colors.primary,
            ),
            initialValue: statusFilter,
            onSelected: (value) {
              ref.read(goalStatusFilterProvider.notifier).select(value);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: GoalStatusFilter.all,
                child: Text('Todas (activas y logradas)'),
              ),
              PopupMenuItem(
                value: GoalStatusFilter.active,
                child: Text('Solo activas'),
              ),
              PopupMenuItem(
                value: GoalStatusFilter.completed,
                child: Text('Solo logradas'),
              ),
            ],
          ),
        ],
      ),
      body: asyncState.when(
        loading: () => const Center(child: CheckpointsArrowSpinner()),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (state) {
          List<Goal> baseGoals;
          switch (scopeFilter) {
            case GoalsListFilter.all:
              baseGoals = state.goals
                  .where((g) => g.year == state.selectedYear)
                  .toList()
                ..sort((a, b) {
                  if (a.isCompleted != b.isCompleted) {
                    return a.isCompleted ? 1 : -1;
                  }
                  if (a.scope != b.scope) {
                    return a.scope.index.compareTo(b.scope.index);
                  }
                  return b.updatedAt.compareTo(a.updatedAt);
                });
            case GoalsListFilter.monthly:
              baseGoals = state.goalsForMonth(selectedMonth);
            case GoalsListFilter.undated:
              baseGoals = state.undatedGoals;
          }

          var filteredGoals = selectedCategoryId == null
              ? baseGoals
              : baseGoals
                  .where((g) => g.categoryId == selectedCategoryId)
                  .toList();

          if (statusFilter == GoalStatusFilter.active) {
            filteredGoals =
                filteredGoals.where((g) => !g.isCompleted).toList();
          } else if (statusFilter == GoalStatusFilter.completed) {
            filteredGoals =
                filteredGoals.where((g) => g.isCompleted).toList();
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<GoalsListFilter>(
                    segments: const [
                      ButtonSegment(
                        value: GoalsListFilter.all,
                        label: Text('Todas'),
                      ),
                      ButtonSegment(
                        value: GoalsListFilter.monthly,
                        label: Text('Por mes'),
                      ),
                      ButtonSegment(
                        value: GoalsListFilter.undated,
                        label: Text('Sin fecha'),
                      ),
                    ],
                    selected: {scopeFilter},
                    onSelectionChanged: (set) {
                      ref
                          .read(goalsListFilterProvider.notifier)
                          .select(set.first);
                    },
                  ),
                ),
              ),
              if (scopeFilter == GoalsListFilter.monthly)
                SizedBox(
                  height: 70,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    itemCount: 12,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (ctx, index) {
                      final month = index + 1;
                      final isSelected = month == selectedMonth;
                      final goalsInMonth = state.goalsForMonth(month);
                      final doneCount =
                          goalsInMonth.where((g) => g.isCompleted).length;

                      return InkWell(
                        onTap: () => ref
                            .read(selectedMonthProvider.notifier)
                            .selectMonth(month),
                        borderRadius: BorderRadius.circular(14),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: 68,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? colors.primary
                                : colors.surface.withValues(alpha: 0.90),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color:
                                  isSelected ? colors.primary : colors.outline,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                AppConstants.shortMonthName(month),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: isSelected
                                      ? colors.onPrimary
                                      : colors.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                goalsInMonth.isEmpty
                                    ? '—'
                                    : '$doneCount/${goalsInMonth.length}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: isSelected
                                      ? colors.onPrimary.withValues(alpha: 0.85)
                                      : colors.onSurface
                                          .withValues(alpha: 0.58),
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              SizedBox(
                height: 46,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        selected: selectedCategoryId == null,
                        label: const Text('Todas'),
                        onSelected: (_) => ref
                            .read(monthlyCategoryFilterProvider.notifier)
                            .select(null),
                      ),
                    ),
                    for (final cat in state.categories)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          selected: selectedCategoryId == cat.id,
                          avatar: Icon(
                            AppConstants.iconForKey(cat.iconKey),
                            size: 15,
                            color: Color(cat.colorValue),
                          ),
                          label: Text(cat.name),
                          onSelected: (_) => ref
                              .read(monthlyCategoryFilterProvider.notifier)
                              .select(
                                selectedCategoryId == cat.id ? null : cat.id,
                              ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: filteredGoals.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                scopeFilter == GoalsListFilter.undated
                                    ? Icons.all_inclusive_rounded
                                    : Icons.checklist_rounded,
                                size: 44,
                                color: colors.primary.withValues(alpha: 0.75),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _emptyTitle(scopeFilter, selectedMonth),
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Agrega metas directas o por progreso para construir tu ruta 2027.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color:
                                      colors.onSurface.withValues(alpha: 0.68),
                                ),
                              ),
                              const SizedBox(height: 16),
                              FilledButton.icon(
                                onPressed: () {
                                  showCreateGoalSheet(
                                    context: context,
                                    initialScope:
                                        scopeFilter == GoalsListFilter.undated
                                            ? GoalScope.undated
                                            : GoalScope.month,
                                    initialMonth: selectedMonth,
                                  );
                                },
                                icon: const Icon(Icons.add_rounded),
                                label: const Text('Crear Checkpoint'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                        itemCount: filteredGoals.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (ctx, index) {
                          final goal = filteredGoals[index];
                          return GoalCard(
                            goal: goal,
                            category: state.categoryById(goal.categoryId),
                            chainLength: state.chainFor(goal.chainId).length,
                            showScopeLabel: scopeFilter == GoalsListFilter.all,
                            isPinnedWidget: pinnedGoalId == goal.id,
                            onPinWidget: () => pinGoalAndCreateWidget(
                              context: context,
                              ref: ref,
                              goal: goal,
                            ),
                            onTap: () {
                              Navigator.of(context).push(
                                checkpointsArrowRoute<void>(
                                  builder: (_) =>
                                      GoalDetailScreen(goalId: goal.id),
                                ),
                              );
                            },
                            onToggleComplete: () =>
                                GoalActionHelpers.handleToggleComplete(
                              context: context,
                              ref: ref,
                              goal: goal,
                            ),
                            onQuickAdd: (delta) =>
                                GoalActionHelpers.handleQuickProgress(
                              context: context,
                              ref: ref,
                              goal: goal,
                              delta: delta,
                            ),
                            onCustomAdd: () =>
                                GoalActionHelpers.handleCustomProgressSheet(
                              context: context,
                              ref: ref,
                              goal: goal,
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _emptyTitle(GoalsListFilter filter, int month) {
    return switch (filter) {
      GoalsListFilter.all => 'Aún no hay metas en esta vista',
      GoalsListFilter.monthly =>
        'Sin metas en ${AppConstants.monthName(month)}',
      GoalsListFilter.undated => 'Aún no hay metas sin fecha',
    };
  }
}
