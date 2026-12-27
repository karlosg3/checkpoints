import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/motion/checkpoints_arrow_widgets.dart';
import '../../../../core/motion/checkpoints_page_route.dart';
import '../../domain/entities/goal_enums.dart';
import '../providers/goals_state_provider.dart';
import '../widgets/create_goal_sheet.dart';
import '../widgets/goal_action_helpers.dart';
import '../widgets/goal_card.dart';
import 'goal_detail_screen.dart';

class UndatedScreen extends ConsumerWidget {
  const UndatedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(checkpointsProvider);
    final selectedCategoryId = ref.watch(undatedCategoryFilterProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sin fecha · 2027'),
      ),
      body: asyncState.when(
        loading: () => const Center(child: CheckpointsArrowSpinner()),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (state) {
          final allUndated = state.undatedGoals;
          final filtered = selectedCategoryId == null
              ? allUndated
              : allUndated
                  .where((g) => g.categoryId == selectedCategoryId)
                  .toList();

          return Column(
            children: [
              SizedBox(
                height: 48,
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
                            .read(undatedCategoryFilterProvider.notifier)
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
                              .read(undatedCategoryFilterProvider.notifier)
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
                child: filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.all_inclusive_rounded,
                                size: 44,
                                color: colors.primary.withValues(alpha: 0.7),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Metas a tu propio ritmo',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Anota aquí todo lo que quieres lograr a lo largo de 2027 sin presión de una fecha fija.',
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
                                    initialScope: GoalScope.undated,
                                  );
                                },
                                icon: const Icon(Icons.add_rounded),
                                label: const Text('Crear meta sin fecha'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (ctx, index) {
                          final goal = filtered[index];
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
