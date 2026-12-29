import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/motion/checkpoints_arrow_widgets.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/goal.dart';
import '../../domain/entities/goal_category.dart';
import '../../domain/entities/goal_enums.dart';
import 'category_badge.dart';

class GoalCard extends StatelessWidget {
  const GoalCard({
    super.key,
    required this.goal,
    required this.category,
    required this.chainLength,
    required this.onTap,
    required this.onToggleComplete,
    required this.onQuickAdd,
    required this.onCustomAdd,
    this.showScopeLabel = false,
    this.isPinnedWidget = false,
    this.onPinWidget,
  });

  final Goal goal;
  final GoalCategory category;
  final int chainLength;
  final VoidCallback onTap;
  final VoidCallback onToggleComplete;
  final void Function(double delta) onQuickAdd;
  final VoidCallback onCustomAdd;
  final bool showScopeLabel;
  final bool isPinnedWidget;
  final VoidCallback? onPinWidget;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final categoryColor = Color(category.colorValue);
    final isDone = goal.isCompleted;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!goal.isProgressBased) ...[
                    _DirectCheckButton(
                      isCompleted: isDone,
                      accentColor: colors.primary,
                      onTap: onToggleComplete,
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            CategoryBadge(category: category, compact: true),
                            if (chainLength > 1 || goal.isConsequent)
                              ChainBadge(
                                order: goal.chainOrder,
                                totalInChain: chainLength,
                              ),
                            if (showScopeLabel) _ScopeTag(goal: goal),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          goal.title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                            decoration:
                                isDone ? TextDecoration.lineThrough : null,
                            color: isDone
                                ? colors.onSurface.withValues(alpha: 0.55)
                                : colors.onSurface,
                          ),
                        ),
                        if (goal.description != null &&
                            goal.description!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            goal.description!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurface.withValues(alpha: 0.68),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (onPinWidget != null)
                    IconButton(
                      tooltip: isPinnedWidget
                          ? 'Fijada en widget'
                          : 'Pinnear meta en widget',
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 32, minHeight: 32),
                      icon: Icon(
                        isPinnedWidget
                            ? Icons.push_pin_rounded
                            : Icons.push_pin_outlined,
                        size: 18,
                        color: isPinnedWidget
                            ? colors.primary
                            : colors.onSurface.withValues(alpha: 0.45),
                      ),
                      onPressed: onPinWidget,
                    ),
                  if (goal.isProgressBased && isDone)
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0.6, end: 1.0),
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.elasticOut,
                      builder: (context, scale, child) =>
                          Transform.scale(scale: scale, child: child),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.north_east_rounded,
                          size: 16,
                          color: colors.primary,
                        ),
                      ),
                    ),
                ],
              ),
              if (goal.isProgressBased) ...[
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${AppFormatters.formatMetricWithUnit(goal.currentValue, goal.unit)} / ${AppFormatters.formatMetricWithUnit(goal.targetValue, goal.unit)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      AppFormatters.formatPercent(goal.rawProgressPercent),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isDone ? colors.primary : categoryColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                CheckpointsArrowProgressBar(
                  progress: goal.progressRatio,
                  accentColor: isDone ? colors.primary : categoryColor,
                  height: 8,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final step in goal.stepPresets.take(3))
                      _QuickStepChip(
                        label: '+${AppFormatters.formatMetric(step)}',
                        accentColor: isDone ? colors.primary : categoryColor,
                        onTap: () => onQuickAdd(step),
                      ),
                    _QuickStepChip(
                      label: '+ Otro',
                      accentColor: colors.onSurface.withValues(alpha: 0.8),
                      outlined: true,
                      onTap: onCustomAdd,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DirectCheckButton extends StatelessWidget {
  const _DirectCheckButton({
    required this.isCompleted,
    required this.accentColor,
    required this.onTap,
  });

  final bool isCompleted;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final outline = Theme.of(context).colorScheme.outline;
    return InkResponse(
      onTap: onTap,
      radius: 24,
      child: AnimatedScale(
        scale: isCompleted ? 1.06 : 1.0,
        duration: const Duration(milliseconds: 360),
        curve: Curves.elasticOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: 28,
          height: 28,
          margin: const EdgeInsets.only(top: 2),
          decoration: BoxDecoration(
            color: isCompleted ? accentColor : Colors.transparent,
            shape: BoxShape.circle,
            border: Border.all(
              color: isCompleted ? accentColor : outline,
              width: 2,
            ),
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            transitionBuilder: (child, anim) =>
                ScaleTransition(scale: anim, child: child),
            child: isCompleted
                ? Icon(
                    Icons.north_east_rounded,
                    key: const ValueKey('done'),
                    size: 16,
                    color: Theme.of(context).colorScheme.onPrimary,
                  )
                : Center(
                    key: const ValueKey('dot'),
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.45),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _QuickStepChip extends StatelessWidget {
  const _QuickStepChip({
    required this.label,
    required this.accentColor,
    required this.onTap,
    this.outlined = false,
  });

  final String label;
  final Color accentColor;
  final VoidCallback onTap;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: outlined
          ? Colors.transparent
          : accentColor.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: outlined
                  ? colors.outline
                  : accentColor.withValues(alpha: 0.35),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: outlined ? colors.onSurface : accentColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}

class _ScopeTag extends StatelessWidget {
  const _ScopeTag({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final label = switch (goal.scope) {
      GoalScope.year => 'Año ${goal.year}',
      GoalScope.month =>
        '${AppConstants.shortMonthName(goal.month ?? 1)} ${goal.year}',
      GoalScope.undated => 'Sin fecha',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: colors.onSurface.withValues(alpha: 0.72),
        ),
      ),
    );
  }
}
