import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../goals/presentation/providers/goals_state_provider.dart';
import '../../domain/home_widget_kind.dart';
import '../providers/home_widget_providers.dart';

/// Settings card in Logros y Ajustes allowing one-tap pinning of the Annual,
/// Monthly, and Pinned Goal Android home-screen widgets.
class HomeWidgetsSettingsCard extends ConsumerWidget {
  const HomeWidgetsSettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(checkpointsProvider).asData?.value;
    final selectedMonth = ref.watch(selectedMonthProvider);
    final pinnedGoalId = ref.watch(pinnedWidgetGoalIdProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final yearGoal = state?.primaryYearGoal;
    final monthGoals = state?.goalsForMonth(selectedMonth) ?? const [];
    final featuredMonthGoal =
        monthGoals.where((g) => !g.isCompleted).firstOrNull ??
            monthGoals.firstOrNull;
    final pinnedGoal =
        (state == null || pinnedGoalId == null) ? null : state.goalById(pinnedGoalId);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.widgets_outlined, color: colors.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Widgets en pantalla de inicio',
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Mantén tu meta anual, mensual o una meta fijada siempre a la vista en tu launcher. Se actualizan automáticamente.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurface.withValues(alpha: 0.72),
              ),
            ),
            const SizedBox(height: 12),
            _WidgetRowTile(
              icon: Icons.flag_rounded,
              title: 'Widget Anual',
              subtitle: yearGoal?.title ?? 'Sin Meta del Año definida aún',
              onAdd: () => requestAddHomeWidget(
                context: context,
                ref: ref,
                kind: HomeWidgetKind.year,
                label: 'Meta del Año',
              ),
            ),
            const Divider(height: 12),
            _WidgetRowTile(
              icon: Icons.calendar_month_rounded,
              title: 'Widget Mensual (${AppConstants.monthName(selectedMonth)})',
              subtitle: featuredMonthGoal?.title ?? 'Sin meta en este mes',
              onAdd: () => requestAddHomeWidget(
                context: context,
                ref: ref,
                kind: HomeWidgetKind.month,
                label: 'Meta del Mes',
              ),
            ),
            const Divider(height: 12),
            _WidgetRowTile(
              icon: Icons.push_pin_rounded,
              title: 'Widget Fijo (Pinnear meta)',
              subtitle: pinnedGoal?.title ??
                  'Toca "Pinnear meta" en cualquier Checkpoint para fijarla aquí',
              onAdd: () => requestAddHomeWidget(
                context: context,
                ref: ref,
                kind: HomeWidgetKind.pinned,
                label: 'Meta Fijada',
              ),
            ),
            if (pinnedGoal != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () async {
                    await ref
                        .read(pinnedWidgetGoalIdProvider.notifier)
                        .unpin();
                    await syncHomeWidgetsFromWidgetRef(ref);
                  },
                  icon: const Icon(Icons.push_pin_outlined, size: 16),
                  label: const Text('Quitar meta fijada'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _WidgetRowTile extends StatelessWidget {
  const _WidgetRowTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onAdd,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: colors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurface.withValues(alpha: 0.68),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        FilledButton.tonal(
          onPressed: onAdd,
          style: FilledButton.styleFrom(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          child: const Text('Agregar'),
        ),
      ],
    );
  }
}
