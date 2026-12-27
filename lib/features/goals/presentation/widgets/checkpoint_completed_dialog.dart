import 'package:material_ui/material_ui.dart';

import '../../../../core/motion/checkpoints_arrow_widgets.dart';
import '../../domain/entities/goal.dart';

/// Shows a celebratory prompt with the animated Checkpoints logo assembly
/// when a goal is achieved and asks whether to define a consequent Checkpoint.
Future<bool> showCheckpointCompletedDialog({
  required BuildContext context,
  required Goal completedGoal,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final colors = theme.colorScheme;
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CheckpointsCelebrationEmblem(size: 96),
            const SizedBox(height: 12),
            Text(
              '¡Checkpoint alcanzado!',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              completedGoal.title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'No tiene por qué terminar aquí. ¿Quieres definir una meta consecuente para llevar este logro al siguiente nivel?',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurface.withValues(alpha: 0.72),
              ),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        actions: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: () => Navigator.of(ctx).pop(true),
                icon: const Icon(Icons.route_rounded),
                label: const Text('Crear meta consecuente'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Listo por ahora'),
              ),
            ],
          ),
        ],
      );
    },
  );
  return result ?? false;
}
