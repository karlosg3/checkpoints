import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/motion/checkpoints_arrow_widgets.dart';
import '../../domain/entities/update_check_result.dart';
import '../providers/update_providers.dart';
import 'update_dialog.dart';

/// Settings card in InsightsScreen allowing the user to inspect the installed
/// version, check GitHub Releases manually, and download/install updates in-app.
class UpdateSettingsCard extends ConsumerWidget {
  const UpdateSettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final updateState = ref.watch(updateProvider);
    final result = updateState.result;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isBusy = updateState.isBusyInstall;
    final stage = updateState.installStage;

    final statusText = switch (result?.status) {
      UpdateCheckStatus.updateAvailable =>
        'Nueva versión ${result!.latestRelease!.version.display} disponible en GitHub.',
      UpdateCheckStatus.upToDate =>
        'Estás al día con la última versión publicada (${result!.currentVersion.display}).',
      UpdateCheckStatus.noReleasesYet =>
        'Aún no hay releases publicados en ${AppConstants.githubOwner}/${AppConstants.githubRepo}.',
      UpdateCheckStatus.error =>
        result!.errorMessage ?? 'No se pudo consultar GitHub Releases.',
      _ =>
        'Consulta los releases de ${AppConstants.githubOwner}/${AppConstants.githubRepo} para recibir mejoras.',
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.system_update_outlined,
                  size: 18,
                  color: colors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Actualizaciones',
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    updateState.currentVersion.displayWithBuild,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface.withValues(alpha: 0.78),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              statusText,
              style: theme.textTheme.bodySmall?.copyWith(
                color: result?.status == UpdateCheckStatus.updateAvailable
                    ? colors.primary
                    : colors.onSurface.withValues(alpha: 0.72),
                fontWeight: result?.status == UpdateCheckStatus.updateAvailable
                    ? FontWeight.w700
                    : FontWeight.w400,
              ),
            ),
            if (isBusy) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      stage == UpdateInstallStage.verifying
                          ? 'Verificando SHA-256...'
                          : 'Descargando actualización...',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    updateState.downloadProgress != null
                        ? '${(updateState.downloadProgress! * 100).round()}%'
                        : '',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colors.primary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              CheckpointsArrowProgressBar(
                progress: updateState.downloadProgress ?? 0.0,
                accentColor: colors.primary,
                height: 8,
                duration: const Duration(milliseconds: 180),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: stage == UpdateInstallStage.downloading
                    ? () => ref.read(updateProvider.notifier).cancelDownload()
                    : null,
                child: const Text('Cancelar descarga'),
              ),
            ] else ...[
              if (updateState.installErrorMessage != null) ...[
                const SizedBox(height: 8),
                Text(
                  updateState.installErrorMessage!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: stage == UpdateInstallStage.needsPermission
                        ? colors.primary
                        : colors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: updateState.isChecking
                        ? null
                        : () async {
                            final checked = await ref
                                .read(updateProvider.notifier)
                                .checkNow();
                            if (checked.hasUpdate && context.mounted) {
                              await showReleaseDetailsDialog(
                                context: context,
                                currentVersion: checked.currentVersion,
                                release: checked.latestRelease!,
                              );
                            }
                          },
                    icon: updateState.isChecking
                        ? const CheckpointsArrowSpinner(size: 16)
                        : const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(
                      updateState.isChecking
                          ? 'Buscando...'
                          : 'Buscar actualizaciones',
                    ),
                  ),
                  if (result != null && result.hasUpdate)
                    FilledButton.icon(
                      onPressed: () {
                        if (updateState.supportsInAppInstall &&
                            result.latestRelease!.hasApkAsset) {
                          ref
                              .read(updateProvider.notifier)
                              .downloadAndInstall();
                        } else {
                          showReleaseDetailsDialog(
                            context: context,
                            currentVersion: updateState.currentVersion,
                            release: result.latestRelease!,
                          );
                        }
                      },
                      icon: const Icon(Icons.system_update_outlined, size: 18),
                      label: Text(
                        switch (stage) {
                          UpdateInstallStage.readyToInstall =>
                            'Instalar ${result.latestRelease!.version.display}',
                          UpdateInstallStage.needsPermission =>
                            'Abrir permiso e instalar',
                          _ =>
                            'Instalar ${result.latestRelease!.version.display}',
                        },
                      ),
                    )
                  else
                    TextButton.icon(
                      onPressed: () => launchExternalReleaseUrl(
                        context,
                        AppConstants.githubReleasesUrl,
                      ),
                      icon: const Icon(Icons.open_in_new_rounded, size: 16),
                      label: const Text('Ver releases'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
