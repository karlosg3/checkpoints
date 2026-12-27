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
import '../widgets/goal_card.dart';
import '../widgets/year_goal_hero_card.dart';
import 'goal_detail_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({
    super.key,
    required this.onNavigateToTab,
  });

  final void Function(int index) onNavigateToTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(checkpointsProvider);
    final selectedMonth = ref.watch(selectedMonthProvider);
    final themeMode = ref.watch(themeModeProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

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
          final activeUndated =
              state.undatedGoals.where((g) => !g.isCompleted).take(4).toList();

          return RefreshIndicator(
            onRefresh: () => ref.read(checkpointsProvider.notifier).refresh(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              children: [
                const UpdateAvailableBanner(),
                YearGoalHeroCard(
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
                      : () => GoalActionHelpers.handleCustomProgressSheet(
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
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _MetricTile(
                        label: 'Logrados',
                        value: '${state.completedGoalsCount}',
                        accent: colors.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricTile(
                        label: 'Activas',
                        value: '${state.activeGoalsCount}',
                        accent: const Color(0xFF3B82F6),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricTile(
                        label: 'Cadenas',
                        value: '${state.multiStepChainsCount}',
                        accent: const Color(0xFFF59E0B),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                _SectionHeader(
                  title: '${AppConstants.monthName(selectedMonth)} 2027',
                  actionLabel: 'Ver meses',
                  onAction: () => onNavigateToTab(1),
                ),
                const SizedBox(height: 10),
                if (monthGoals.isEmpty)
                  _EmptySectionCard(
                    icon: Icons.calendar_month_outlined,
                    title:
                        'Sin metas en ${AppConstants.monthName(selectedMonth)}',
                    subtitle:
                        'Agrega tu primer checkpoint mensual para mantener ritmo constante.',
                    buttonLabel: 'Agregar meta mensual',
                    onPressed: () {
                      showCreateGoalSheet(
                        context: context,
                        initialScope: GoalScope.month,
                        initialMonth: selectedMonth,
                      );
                    },
                  )
                else
                  for (final goal in monthGoals.take(4)) ...[
                    GoalCard(
                      goal: goal,
                      category: state.categoryById(goal.categoryId),
                      chainLength: state.chainFor(goal.chainId).length,
                      onTap: () => _openDetail(context, goal),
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
                    ),
                    const SizedBox(height: 10),
                  ],
                const SizedBox(height: 16),
                _SectionHeader(
                  title: 'A lo largo de 2027 (Sin fecha)',
                  actionLabel: 'Ver todas',
                  onAction: () => onNavigateToTab(2),
                ),
                const SizedBox(height: 10),
                if (activeUndated.isEmpty)
                  _EmptySectionCard(
                    icon: Icons.all_inclusive_rounded,
                    title: 'Aún no hay metas sin fecha',
                    subtitle:
                        'Guarda aquí los logros que quieres cumplir durante 2027 a tu propio ritmo.',
                    buttonLabel: 'Crear meta sin fecha',
                    onPressed: () {
                      showCreateGoalSheet(
                        context: context,
                        initialScope: GoalScope.undated,
                      );
                    },
                  )
                else
                  for (final goal in activeUndated) ...[
                    GoalCard(
                      goal: goal,
                      category: state.categoryById(goal.categoryId),
                      chainLength: state.chainFor(goal.chainId).length,
                      onTap: () => _openDetail(context, goal),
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
                    ),
                    const SizedBox(height: 10),
                  ],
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

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: accent,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.68),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
        TextButton(
          onPressed: onAction,
          child: Text(actionLabel),
        ),
      ],
    );
  }
}

class _EmptySectionCard extends StatelessWidget {
  const _EmptySectionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: colors.primary, size: 22),
            const SizedBox(height: 10),
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurface.withValues(alpha: 0.68),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onPressed,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(buttonLabel),
            ),
          ],
        ),
      ),
    );
  }
}
