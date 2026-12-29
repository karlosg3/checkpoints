import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/motion/checkpoints_arrow_widgets.dart';
import '../../../../core/motion/checkpoints_page_route.dart';
import '../../../../core/utils/formatters.dart';
import '../../../updates/presentation/widgets/update_settings_card.dart';
import '../../../widgets/presentation/widgets/home_widgets_settings_card.dart';
import '../providers/goals_state_provider.dart';
import '../providers/theme_mode_provider.dart';
import '../widgets/category_badge.dart';
import '../widgets/checkpoints_brand_mark.dart';
import 'goal_detail_screen.dart';
import 'splash_screen.dart';

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(checkpointsProvider);
    final themeMode = ref.watch(themeModeProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Logros y Ajustes'),
      ),
      body: asyncState.when(
        loading: () => const Center(child: CheckpointsArrowSpinner()),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (state) {
          final yearGoals =
              state.goals.where((g) => g.year == state.selectedYear).toList();
          final completed = state.completedGoals;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _SummaryKpiCard(
                      label: 'Logrados',
                      value: '${state.completedGoalsCount}',
                      accent: colors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SummaryKpiCard(
                      label: 'Activas',
                      value: '${state.activeGoalsCount}',
                      accent: const Color(0xFF3B82F6),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SummaryKpiCard(
                      label: 'Cadenas',
                      value: '${state.multiStepChainsCount}',
                      accent: const Color(0xFFF59E0B),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Balance por categoría',
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => _showAddCategoryDialog(
                              context,
                              ref,
                            ),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Nueva'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      for (final cat in state.categories) ...[
                        Builder(
                          builder: (_) {
                            final catGoals = yearGoals
                                .where((g) => g.categoryId == cat.id)
                                .toList();
                            final catDone =
                                catGoals.where((g) => g.isCompleted).length;
                            final ratio = catGoals.isEmpty
                                ? 0.0
                                : catDone / catGoals.length;
                            final catColor = Color(cat.colorValue);

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        AppConstants.iconForKey(cat.iconKey),
                                        size: 16,
                                        color: catColor,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          cat.name,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '$catDone / ${catGoals.length}',
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: colors.onSurface
                                              .withValues(alpha: 0.72),
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  CheckpointsArrowProgressBar(
                                    progress: ratio,
                                    accentColor: catColor,
                                    height: 7,
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.emoji_events_outlined,
                            size: 18,
                            color: colors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Muro de Checkpoints logrados',
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (completed.isEmpty)
                        Text(
                          'Cuando completes tus metas de 2027, aparecerán aquí como hitos conquistados.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurface.withValues(alpha: 0.68),
                          ),
                        )
                      else
                        for (final goal in completed.take(10)) ...[
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            onTap: () {
                              Navigator.of(context).push(
                                checkpointsArrowRoute<void>(
                                  builder: (_) =>
                                      GoalDetailScreen(goalId: goal.id),
                                ),
                              );
                            },
                            leading: CircleAvatar(
                              radius: 18,
                              backgroundColor:
                                  colors.primary.withValues(alpha: 0.16),
                              child: Icon(
                                Icons.north_east_rounded,
                                size: 18,
                                color: colors.primary,
                              ),
                            ),
                            title: Text(
                              goal.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  CategoryBadge(
                                    category: state.categoryById(
                                      goal.categoryId,
                                    ),
                                    compact: true,
                                  ),
                                  if (goal.completedAt != null)
                                    Text(
                                      AppFormatters.formatShortDate(
                                        goal.completedAt!,
                                      ),
                                      style: theme.textTheme.bodySmall,
                                    ),
                                ],
                              ),
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                          ),
                          if (goal != completed.take(10).last)
                            const Divider(height: 1),
                        ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Apariencia',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          segments: const [
                            ButtonSegment(
                              value: ThemeMode.system,
                              icon: Icon(Icons.brightness_auto_rounded),
                              label: Text('Sistema'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              icon: Icon(Icons.dark_mode_rounded),
                              label: Text('Oscuro'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.light,
                              icon: Icon(Icons.light_mode_rounded),
                              label: Text('Claro'),
                            ),
                          ],
                          selected: {themeMode},
                          onSelectionChanged: (set) {
                            ref
                                .read(themeModeProvider.notifier)
                                .setThemeMode(set.first);
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            ref.read(splashProvider.notifier).replaySplash();
                          },
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('Ver animación de inicio (Splash)'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const HomeWidgetsSettingsCard(),
              const SizedBox(height: 16),
              const UpdateSettingsCard(),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Respaldo local (JSON)',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Tus datos viven únicamente en tu dispositivo. Exporta tu respaldo JSON cuando quieras guardarlo o migrarlo.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurface.withValues(alpha: 0.68),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _showExportBackupDialog(
                                context,
                                ref,
                              ),
                              icon: const Icon(Icons.download_rounded),
                              label: const Text('Exportar JSON'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.tonalIcon(
                              onPressed: () => _showImportBackupDialog(
                                context,
                                ref,
                              ),
                              icon: const Icon(Icons.upload_rounded),
                              label: const Text('Importar JSON'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CheckpointsBrandMark(size: 24),
                    const SizedBox(width: 8),
                    Text(
                      'Checkpoints · 2027',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.onSurface.withValues(alpha: 0.55),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showAddCategoryDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final nameController = TextEditingController();
    var selectedIcon = 'star';
    var selectedColor = AppConstants.categoryColorOptions.first;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Nueva categoría'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Nombre',
                    hintText: 'Ej. Viajes, Creatividad, Estudio...',
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Ícono',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final entry in AppConstants.categoryIcons.entries)
                      ChoiceChip(
                        selected: selectedIcon == entry.key,
                        label: Icon(entry.value, size: 18),
                        onSelected: (_) =>
                            setState(() => selectedIcon = entry.key),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Color',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final colorVal in AppConstants.categoryColorOptions)
                      GestureDetector(
                        onTap: () => setState(() => selectedColor = colorVal),
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: Color(colorVal),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selectedColor == colorVal
                                  ? Colors.white
                                  : Colors.transparent,
                              width: 2.5,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isEmpty) return;
                await ref.read(checkpointsProvider.notifier).addCustomCategory(
                      name: name,
                      iconKey: selectedIcon,
                      colorValue: selectedColor,
                    );
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Agregar'),
            ),
          ],
        ),
      ),
    );
    nameController.dispose();
  }

  Future<void> _showExportBackupDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final json =
        await ref.read(checkpointsProvider.notifier).exportBackupJson();
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Respaldo JSON'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
              json,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cerrar'),
          ),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: json));
              if (ctx.mounted) {
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Respaldo JSON copiado al portapapeles.'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('Copiar JSON'),
          ),
        ],
      ),
    );
  }

  Future<void> _showImportBackupDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final controller = TextEditingController();
    String? errorMsg;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Importar respaldo JSON'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Pega aquí tu respaldo JSON de Checkpoints. Esto reemplazará los datos actuales en este dispositivo.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                maxLines: 6,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                decoration: InputDecoration(
                  hintText: '{ "app": "Checkpoints", ... }',
                  errorText: errorMsg,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  await ref
                      .read(checkpointsProvider.notifier)
                      .importBackupJson(controller.text.trim());
                  if (ctx.mounted) {
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Respaldo restaurado correctamente.'),
                      ),
                    );
                  }
                } catch (e) {
                  setState(() => errorMsg = 'JSON inválido: $e');
                }
              },
              child: const Text('Restaurar'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }
}

class _SummaryKpiCard extends StatelessWidget {
  const _SummaryKpiCard({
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

