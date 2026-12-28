import 'package:material_ui/material_ui.dart';

import '../../../../core/motion/checkpoints_arrow_widgets.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/goal.dart';
import '../../domain/entities/goal_category.dart';
import 'category_badge.dart';

class YearGoalHeroCard extends StatelessWidget {
  const YearGoalHeroCard({
    super.key,
    required this.year,
    required this.goal,
    required this.category,
    required this.chainLength,
    required this.onCreateYearGoal,
    required this.onOpenGoal,
    required this.onQuickAdd,
    required this.onToggleComplete,
    required this.onCreateConsequent,
  });

  final int year;
  final Goal? goal;
  final GoalCategory? category;
  final int chainLength;
  final VoidCallback onCreateYearGoal;
  final VoidCallback? onOpenGoal;
  final VoidCallback? onQuickAdd;
  final VoidCallback? onToggleComplete;
  final VoidCallback? onCreateConsequent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    if (goal == null || category == null) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [
                    const Color(0xFF23322D).withValues(alpha: 0.94),
                    const Color(0xFF232732).withValues(alpha: 0.94),
                  ]
                : [
                    const Color(0xFFECFDF5).withValues(alpha: 0.96),
                    const Color(0xFFFFFFFF).withValues(alpha: 0.96),
                  ],
          ),
          border: Border.all(
            color: colors.primary.withValues(alpha: 0.35),
            width: 1.2,
          ),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome_rounded, color: colors.primary, size: 18),
                const SizedBox(width: 8),
                Text(
                  'META DEL AÑO $year',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: colors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Define tu gran Checkpoint de $year',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tu meta principal del año se mantendrá siempre visible aquí como tu brújula.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurface.withValues(alpha: 0.72),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onCreateYearGoal,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Definir Meta del Año'),
            ),
          ],
        ),
      );
    }

    final activeGoal = goal!;
    final activeCategory = category!;
    final isDone = activeGoal.isCompleted;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  const Color(0xFF22332D).withValues(alpha: 0.94),
                  const Color(0xFF232732).withValues(alpha: 0.94),
                ]
              : [
                  const Color(0xFFEFFDF5).withValues(alpha: 0.96),
                  const Color(0xFFFFFFFF).withValues(alpha: 0.96),
                ],
        ),
        border: Border.all(
          color: colors.primary.withValues(alpha: 0.42),
          width: 1.2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpenGoal,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.flag_rounded, color: colors.primary, size: 18),
                  const SizedBox(width: 6),
                  Text(
                    'META DEL AÑO $year',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                      color: colors.primary,
                    ),
                  ),
                  const Spacer(),
                  if (chainLength > 1 || activeGoal.isConsequent)
                    ChainBadge(
                      order: activeGoal.chainOrder,
                      totalInChain: chainLength,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CategoryBadge(category: activeCategory, compact: true),
                        const SizedBox(height: 10),
                        Text(
                          activeGoal.title,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                        if (activeGoal.description != null &&
                            activeGoal.description!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            activeGoal.description!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onSurface.withValues(alpha: 0.72),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  CheckpointsOrbitProgress(
                    progress: activeGoal.progressRatio,
                    accentColor: colors.primary,
                    size: 74,
                    centerLabel: AppFormatters.formatPercent(
                      activeGoal.rawProgressPercent,
                    ),
                  ),
                ],
              ),
              if (activeGoal.isProgressBased) ...[
                const SizedBox(height: 14),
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
                        color: colors.primary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                CheckpointsArrowProgressBar(
                  progress: activeGoal.progressRatio,
                  accentColor: colors.primary,
                  height: 10,
                ),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 8,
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
                            : Icons.check_circle_outline_rounded,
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
            ],
          ),
        ),
      ),
    );
  }
}
