import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/motion/checkpoints_arrow_widgets.dart';
import '../../../../core/motion/checkpoints_page_route.dart';
import '../../../updates/presentation/widgets/update_available_banner.dart';
import '../../domain/entities/goal.dart';
import '../../domain/entities/goal_enums.dart';
import '../providers/goals_state_provider.dart';
import '../providers/theme_mode_provider.dart';
import '../widgets/checkpoints_brand_mark.dart';
import '../widgets/create_goal_sheet.dart';
import '../widgets/goal_action_helpers.dart';
import '../widgets/month_goal_hero_card.dart';
import '../widgets/year_goal_hero_card.dart';
import 'goal_detail_screen.dart';

/// Full-screen architectural canvas displaying the 2027 Year Goal and the
/// featured Month Goal edge-to-edge over the blueprint background without
/// boxed cards.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({
    super.key,
    required this.onOpenGoalsList,
  });

  final VoidCallback onOpenGoalsList;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(checkpointsProvider);
    final selectedMonth = ref.watch(selectedMonthProvider);
    final themeMode = ref.watch(themeModeProvider);
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const CheckpointsBrandMark(size: 32),
            const SizedBox(width: 10),
            const Text('Checkpoints'),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${AppConstants.targetYear}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: colors.primary,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Cambiar tema',
            icon: Icon(
              switch (themeMode) {
                ThemeMode.dark => Icons.dark_mode_rounded,
                ThemeMode.light => Icons.light_mode_rounded,
                ThemeMode.system => Icons.brightness_auto_rounded,
              },
            ),
            onPressed: () {
              final next = switch (themeMode) {
                ThemeMode.system => ThemeMode.dark,
                ThemeMode.dark => ThemeMode.light,
                ThemeMode.light => ThemeMode.system,
              };
              ref.read(themeModeProvider.notifier).setThemeMode(next);
            },
          ),
        ],
      ),
      body: asyncState.when(
        loading: () => const Center(child: CheckpointsArrowSpinner()),
        error: (err, _) => Center(child: Text('Error al cargar metas: $err')),
        data: (state) {
          final yearGoal = state.primaryYearGoal;
          final yearGoalCategory =
              yearGoal == null ? null : state.categoryById(yearGoal.categoryId);
          final yearGoalChainLength =
              yearGoal == null ? 0 : state.chainFor(yearGoal.chainId).length;

          final monthGoals = state.goalsForMonth(selectedMonth);
          final featuredMonthGoal =
              monthGoals.where((g) => !g.isCompleted).firstOrNull ??
                  monthGoals.firstOrNull;
          final monthGoalCategory = featuredMonthGoal == null
              ? null
              : state.categoryById(featuredMonthGoal.categoryId);
          final monthGoalChainLength = featuredMonthGoal == null
              ? 0
              : state.chainFor(featuredMonthGoal.chainId).length;
          final extraMonthGoals =
              monthGoals.length > 1 ? monthGoals.length - 1 : 0;

          return RefreshIndicator(
            onRefresh: () => ref.read(checkpointsProvider.notifier).refresh(),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: UpdateAvailableBanner(),
                  ),
                ),
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: YearGoalHeroCard(
                          year: state.selectedYear,
                          goal: yearGoal,
                          category: yearGoalCategory,
                          chainLength: yearGoalChainLength,
                          onCreateYearGoal: () {
                            showCreateGoalSheet(
                              context: context,
                              initialScope: GoalScope.year,
                            );
                          },
                          onOpenGoal: yearGoal == null
                              ? null
                              : () => _openDetail(context, yearGoal),
                          onQuickAdd: yearGoal == null
                              ? null
                              : () =>
                                  GoalActionHelpers.handleCustomProgressSheet(
                                    context: context,
                                    ref: ref,
                                    goal: yearGoal,
                                  ),
                          onToggleComplete: yearGoal == null
                              ? null
                              : () => GoalActionHelpers.handleToggleComplete(
                                    context: context,
                                    ref: ref,
                                    goal: yearGoal,
                                  ),
                          onCreateConsequent: yearGoal == null
                              ? null
                              : () => showCreateGoalSheet(
                                    context: context,
                                    parentGoalForConsequent: yearGoal,
                                  ),
                        ),
                      ),
                      const _BlueprintHorizonDivider(),
                      Expanded(
                        child: MonthGoalHeroCard(
                          year: state.selectedYear,
                          month: selectedMonth,
                          goal: featuredMonthGoal,
                          category: monthGoalCategory,
                          chainLength: monthGoalChainLength,
                          extraGoalsCount: extraMonthGoals,
                          onPreviousMonth: () {
                            final prev =
                                selectedMonth > 1 ? selectedMonth - 1 : 12;
                            ref
                                .read(selectedMonthProvider.notifier)
                                .selectMonth(prev);
                          },
                          onNextMonth: () {
                            final next =
                                selectedMonth < 12 ? selectedMonth + 1 : 1;
                            ref
                                .read(selectedMonthProvider.notifier)
                                .selectMonth(next);
                          },
                          onCreateMonthGoal: () {
                            showCreateGoalSheet(
                              context: context,
                              initialScope: GoalScope.month,
                              initialMonth: selectedMonth,
                            );
                          },
                          onOpenGoal: featuredMonthGoal == null
                              ? null
                              : () => _openDetail(context, featuredMonthGoal),
                          onQuickAdd: featuredMonthGoal == null
                              ? null
                              : () =>
                                  GoalActionHelpers.handleCustomProgressSheet(
                                    context: context,
                                    ref: ref,
                                    goal: featuredMonthGoal,
                                  ),
                          onToggleComplete: featuredMonthGoal == null
                              ? null
                              : () => GoalActionHelpers.handleToggleComplete(
                                    context: context,
                                    ref: ref,
                                    goal: featuredMonthGoal,
                                  ),
                          onCreateConsequent: featuredMonthGoal == null
                              ? null
                              : () => showCreateGoalSheet(
                                    context: context,
                                    parentGoalForConsequent: featuredMonthGoal,
                                  ),
                          onViewAllInList: onOpenGoalsList,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openDetail(BuildContext context, Goal goal) {
    Navigator.of(context).push(
      checkpointsArrowRoute<void>(
        builder: (_) => GoalDetailScreen(goalId: goal.id),
      ),
    );
  }
}

/// Subtle architectural blueprint hairline separating the Year horizon above
/// from the Monthly focus below without enclosing either in a boxed card.
class _BlueprintHorizonDivider extends StatelessWidget {
  const _BlueprintHorizonDivider();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final lineColor = colors.onSurface.withValues(alpha: 0.14);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    lineColor.withValues(alpha: 0.0),
                    lineColor,
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Icon(
              Icons.north_east_rounded,
              size: 14,
              color: colors.primary.withValues(alpha: 0.72),
            ),
          ),
          Expanded(
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    lineColor,
                    lineColor.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
