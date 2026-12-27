import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/goal.dart';
import '../../domain/entities/goal_enums.dart';

class ChainTimelineWidget extends StatelessWidget {
  const ChainTimelineWidget({
    super.key,
    required this.chain,
    required this.currentGoalId,
    required this.onSelectGoal,
    required this.onAddConsequent,
  });

  final List<Goal> chain;
  final String currentGoalId;
  final void Function(Goal goal) onSelectGoal;
  final VoidCallback onAddConsequent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.route_rounded, size: 18, color: colors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Ruta de Checkpoints',
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '${chain.length} ${chain.length == 1 ? 'etapa' : 'etapas'}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurface.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < chain.length; i++)
              _TimelineNode(
                goal: chain[i],
                isCurrent: chain[i].id == currentGoalId,
                isLast: i == chain.length - 1,
                onTap: () => onSelectGoal(chain[i]),
              ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onAddConsequent,
                icon: const Icon(Icons.north_east_rounded),
                label: const Text('Agregar meta consecuente'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineNode extends StatelessWidget {
  const _TimelineNode({
    required this.goal,
    required this.isCurrent,
    required this.isLast,
    required this.onTap,
  });

  final Goal goal;
  final bool isCurrent;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final nodeColor = goal.isCompleted
        ? colors.primary
        : (isCurrent ? colors.secondary : colors.outline);

    final scopeText = switch (goal.scope) {
      GoalScope.year => 'Meta del año ${goal.year}',
      GoalScope.month =>
        '${AppConstants.monthName(goal.month ?? 1)} ${goal.year}',
      GoalScope.undated => 'Sin fecha · ${goal.year}',
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: goal.isCompleted
                        ? nodeColor
                        : nodeColor.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                    border: Border.all(color: nodeColor, width: 2),
                  ),
                  child: Center(
                    child: goal.isCompleted
                        ? Icon(
                            Icons.north_east_rounded,
                            size: 13,
                            color: colors.onPrimary,
                          )
                        : Text(
                            '${goal.chainOrder}',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: isCurrent
                                  ? colors.primary
                                  : colors.onSurface,
                            ),
                          ),
                  ),
                ),
                if (!isLast) ...[
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.only(top: 3),
                      color: goal.isCompleted
                          ? colors.primary.withValues(alpha: 0.65)
                          : colors.outline.withValues(alpha: 0.55),
                    ),
                  ),
                  Icon(
                    Icons.arrow_drop_down_rounded,
                    size: 18,
                    color: goal.isCompleted
                        ? colors.primary
                        : colors.outline,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 4 : 12),
              child: InkWell(
                onTap: isCurrent ? null : onTap,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isCurrent
                        ? colors.primary.withValues(alpha: 0.1)
                        : colors.surfaceContainerHighest.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isCurrent
                          ? colors.primary.withValues(alpha: 0.45)
                          : Colors.transparent,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Checkpoint #${goal.chainOrder}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: isCurrent
                                  ? colors.primary
                                  : colors.onSurface.withValues(alpha: 0.65),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            scopeText,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 11,
                              color: colors.onSurface.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        goal.title,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (goal.isProgressBased) ...[
                        const SizedBox(height: 4),
                        Text(
                          '${AppFormatters.formatMetricWithUnit(goal.currentValue, goal.unit)} / ${AppFormatters.formatMetricWithUnit(goal.targetValue, goal.unit)} (${AppFormatters.formatPercent(goal.rawProgressPercent)})',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurface.withValues(alpha: 0.7),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
