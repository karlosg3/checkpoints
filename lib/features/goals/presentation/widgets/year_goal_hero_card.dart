import 'package:material_ui/material_ui.dart';

import '../../../../core/motion/checkpoints_arrow_widgets.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/goal.dart';
import '../../domain/entities/goal_category.dart';
import 'category_badge.dart';

/// Borderless full-bleed Year Goal section rendered directly on top of the
/// Checkpoints architectural blueprint canvas.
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

    if (goal == null || category == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _YearEyebrow(year: year),
            const SizedBox(height: 14),
            Text(
              'Define tu gran\nCheckpoint de $year',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.8,
                height: 1.12,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Tu meta principal del año vive aquí a pantalla completa como tu brújula.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurface.withValues(alpha: 0.72),
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),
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

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onOpenGoal,
        splashColor: colors.primary.withValues(alpha: 0.08),
        highlightColor: colors.primary.withValues(alpha: 0.04),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _YearEyebrow(
                year: year,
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
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.7,
                            height: 1.12,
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
                    accentColor: colors.primary,
                    size: 88,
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
                        color: colors.primary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                CheckpointsArrowProgressBar(
                  progress: activeGoal.progressRatio,
                  accentColor: colors.primary,
                  height: 11,
                ),
              ],
              const SizedBox(height: 20),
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

class _YearEyebrow extends StatelessWidget {
  const _YearEyebrow({
    required this.year,
    this.trailing,
  });

  final int year;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: colors.primary,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'META DEL AÑO $year',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.4,
            color: colors.primary,
          ),
        ),
        const Spacer(),
        ?trailing,
      ],
    );
  }
}
