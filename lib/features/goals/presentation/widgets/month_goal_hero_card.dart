import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/motion/checkpoints_arrow_widgets.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/goal.dart';
import '../../domain/entities/goal_category.dart';
import 'category_badge.dart';

/// Borderless full-bleed Month Goal section rendered directly on top of the
/// Checkpoints architectural blueprint canvas.
class MonthGoalHeroCard extends StatelessWidget {
  const MonthGoalHeroCard({
    super.key,
    required this.year,
    required this.month,
    required this.goal,
    required this.category,
    required this.chainLength,
    required this.extraGoalsCount,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onCreateMonthGoal,
    required this.onOpenGoal,
    required this.onQuickAdd,
    required this.onToggleComplete,
    required this.onCreateConsequent,
    required this.onViewAllInList,
  });

  final int year;
  final int month;
  final Goal? goal;
  final GoalCategory? category;
  final int chainLength;
  final int extraGoalsCount;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final VoidCallback onCreateMonthGoal;
  final VoidCallback? onOpenGoal;
  final VoidCallback? onQuickAdd;
  final VoidCallback? onToggleComplete;
  final VoidCallback? onCreateConsequent;
  final VoidCallback onViewAllInList;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final monthLabel = AppConstants.monthName(month).toUpperCase();

    if (goal == null || category == null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 92),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _MonthHeaderRow(
              monthLabel: monthLabel,
              year: year,
              onPreviousMonth: onPreviousMonth,
              onNextMonth: onNextMonth,
            ),
            const SizedBox(height: 14),
            Text(
              'Define tu Meta de ${AppConstants.monthName(month)}',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Mantén desplegado aquí tu foco principal de este mes.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurface.withValues(alpha: 0.72),
                height: 1.45,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.tonalIcon(
              onPressed: onCreateMonthGoal,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Definir Meta del Mes'),
            ),
          ],
        ),
      );
    }

    final activeGoal = goal!;
    final activeCategory = category!;
    final categoryColor = Color(activeCategory.colorValue);
    final isDone = activeGoal.isCompleted;
    final accentColor = isDone ? colors.primary : categoryColor;

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onOpenGoal,
        splashColor: accentColor.withValues(alpha: 0.08),
        highlightColor: accentColor.withValues(alpha: 0.04),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 92),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _MonthHeaderRow(
                monthLabel: monthLabel,
                year: year,
                onPreviousMonth: onPreviousMonth,
                onNextMonth: onNextMonth,
                trailing: (chainLength > 1 || activeGoal.isConsequent)
                    ? ChainBadge(
                        order: activeGoal.chainOrder,
                        totalInChain: chainLength,
                      )
                    : null,
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CategoryBadge(category: activeCategory, compact: true),
                        const SizedBox(height: 12),
                        Text(
                          activeGoal.title,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            height: 1.15,
                          ),
                        ),
                        if (activeGoal.description != null &&
                            activeGoal.description!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            activeGoal.description!,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onSurface.withValues(alpha: 0.74),
                              height: 1.4,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  CheckpointsOrbitProgress(
                    progress: activeGoal.progressRatio,
                    accentColor: accentColor,
                    size: 82,
                    centerLabel: AppFormatters.formatPercent(
                      activeGoal.rawProgressPercent,
                    ),
                  ),
                ],
              ),
              if (activeGoal.isProgressBased) ...[
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${AppFormatters.formatMetricWithUnit(activeGoal.currentValue, activeGoal.unit)} / ${AppFormatters.formatMetricWithUnit(activeGoal.targetValue, activeGoal.unit)}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      AppFormatters.formatPercent(
                        activeGoal.rawProgressPercent,
                      ),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: accentColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                CheckpointsArrowProgressBar(
                  progress: activeGoal.progressRatio,
                  accentColor: accentColor,
                  height: 10,
                ),
              ],
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (activeGoal.isProgressBased)
                    FilledButton.icon(
                      onPressed: onQuickAdd,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Sumar progreso'),
                    )
                  else
                    FilledButton.icon(
                      onPressed: onToggleComplete,
                      icon: Icon(
                        isDone
                            ? Icons.replay_rounded
                            : Icons.north_east_rounded,
                        size: 18,
                      ),
                      label: Text(isDone ? 'Reabrir meta' : 'Marcar lograda'),
                    ),
                  if (isDone)
                    OutlinedButton.icon(
                      onPressed: onCreateConsequent,
                      icon: const Icon(Icons.route_rounded, size: 18),
                      label: const Text('Siguiente Checkpoint'),
                    ),
                ],
              ),
              if (extraGoalsCount > 0) ...[
                const SizedBox(height: 14),
                InkWell(
                  onTap: onViewAllInList,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '+$extraGoalsCount ${extraGoalsCount == 1 ? 'meta más' : 'metas más'} en ${AppConstants.monthName(month)} · Ver lista',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: colors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthHeaderRow extends StatelessWidget {
  const _MonthHeaderRow({
    required this.monthLabel,
    required this.year,
    required this.onPreviousMonth,
    required this.onNextMonth,
    this.trailing,
  });

  final String monthLabel;
  final int year;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(
          Icons.calendar_month_rounded,
          color: colors.primary,
          size: 16,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'META DEL MES · $monthLabel $year',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.3,
              color: colors.onSurface.withValues(alpha: 0.78),
            ),
          ),
        ),
        if (trailing != null) ...[
          trailing!,
          const SizedBox(width: 4),
        ],
        IconButton(
          tooltip: 'Mes anterior',
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
          icon: const Icon(Icons.chevron_left_rounded, size: 22),
          onPressed: onPreviousMonth,
        ),
        IconButton(
          tooltip: 'Mes siguiente',
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
          icon: const Icon(Icons.chevron_right_rounded, size: 22),
          onPressed: onNextMonth,
        ),
      ],
    );
  }
}
