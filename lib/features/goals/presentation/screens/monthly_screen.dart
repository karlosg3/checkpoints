import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/motion/checkpoints_arrow_widgets.dart';
import '../../../../core/motion/checkpoints_page_route.dart';
import '../../domain/entities/goal.dart';
import '../../domain/entities/goal_enums.dart';
import '../providers/goals_state_provider.dart';
import '../widgets/create_goal_sheet.dart';
import '../widgets/goal_action_helpers.dart';
import '../widgets/goal_card.dart';
import 'goal_detail_screen.dart';

class MonthlyScreen extends ConsumerWidget {
  const MonthlyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(checkpointsProvider);
    final selectedMonth = ref.watch(selectedMonthProvider);
    final selectedCategoryId = ref.watch(monthlyCategoryFilterProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('Meses ${AppConstants.targetYear}'),
      ),
      body: asyncState.when(
        loading: () => const Center(child: CheckpointsArrowSpinner()),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (state) {
          final monthGoalsAll = state.goalsForMonth(selectedMonth);
          final filteredGoals = selectedCategoryId == null
              ? monthGoalsAll
              : monthGoalsAll
                  .where((g) => g.categoryId == selectedCategoryId)
                  .toList();

          return Column(
            children: [
              SizedBox(
                height: 74,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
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
                              : colors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected ? colors.primary : colors.outline,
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
                                    : colors.onSurface.withValues(alpha: 0.58),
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
                                Icons.event_note_outlined,
                                size: 44,
                                color: colors.primary.withValues(alpha: 0.7),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Sin metas en ${AppConstants.monthName(selectedMonth)}',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Define metas directas o por progreso para este mes de 2027.',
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
                                    initialScope: GoalScope.month,
                                    initialMonth: selectedMonth,
                                  );
                                },
                                icon: const Icon(Icons.add_rounded),
                                label: Text(
                                  'Crear meta en ${AppConstants.shortMonthName(selectedMonth)}',
                                ),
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
                          final Goal goal = filteredGoals[index];
                          return GoalCard(
                            goal: goal,
                            category: state.categoryById(goal.categoryId),
                            chainLength: state.chainFor(goal.chainId).length,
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
}
