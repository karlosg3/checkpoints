import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/motion/checkpoints_arrow_widgets.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/app_release.dart';
import '../../domain/entities/semantic_version.dart';
import '../../domain/entities/update_check_result.dart';
import '../providers/update_providers.dart';

String? formatBytesSize(int? bytes) {
  if (bytes == null || bytes <= 0) return null;
  final mb = bytes / (1024 * 1024);
  if (mb >= 1) return '${mb.toStringAsFixed(1)} MB';
  final kb = bytes / 1024;
  return '${kb.toStringAsFixed(0)} KB';
}

Future<void> launchExternalReleaseUrl(
  BuildContext context,
  String urlString,
) async {
  final uri = Uri.tryParse(urlString);
  if (uri == null) return;
  final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!launched && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('No se pudo abrir el enlace de descarga en el navegador.'),
      ),
    );
  }
}

Future<void> showReleaseDetailsDialog({
  required BuildContext context,
  required SemanticVersion currentVersion,
  required AppRelease release,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (_) => _ReleaseDetailsDialog(
      currentVersion: currentVersion,
      release: release,
    ),
  );
}

class _ReleaseDetailsDialog extends ConsumerWidget {
  const _ReleaseDetailsDialog({
    required this.currentVersion,
    required this.release,
  });

  final SemanticVersion currentVersion;
  final AppRelease release;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final updateState = ref.watch(updateProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final canInApp = updateState.supportsInAppInstall && release.hasApkAsset;
    final stage = updateState.installStage;
    final isBusy = updateState.isBusyInstall;
    final sizeText = formatBytesSize(release.apkSizeBytes);

    final progressPct = updateState.downloadProgress != null
        ? '${(updateState.downloadProgress! * 100).round()}%'
        : '';

    final downloadedLabel = formatBytesSize(updateState.downloadedBytes);
    final totalLabel =
        formatBytesSize(updateState.totalBytes ?? release.apkSizeBytes);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Row(
        children: [
          Icon(Icons.system_update_rounded, color: colors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Nueva versión ${release.version.display}',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Instalada: ${currentVersion.display}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurface.withValues(alpha: 0.68),
                    ),
                  ),
                  if (sizeText != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        sizeText,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  if (release.publishedAt != null)
                    Text(
                      AppFormatters.formatShortDate(release.publishedAt!),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurface.withValues(alpha: 0.65),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Novedades',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                release.notes.isEmpty
                    ? 'Mejoras de rendimiento y nuevas funciones en Checkpoints.'
                    : release.notes,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              Text(
                'Se instala encima sin borrar tus metas locales.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (isBusy) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        stage == UpdateInstallStage.verifying
                            ? 'Verificando integridad SHA-256...'
                            : 'Descargando actualización...',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      stage == UpdateInstallStage.verifying
                          ? '100%'
                          : progressPct,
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
                  height: 9,
                  duration: const Duration(milliseconds: 180),
                ),
                if (downloadedLabel != null &&
                    totalLabel != null &&
                    stage == UpdateInstallStage.downloading) ...[
                  const SizedBox(height: 4),
                  Text(
                    '$downloadedLabel / $totalLabel',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurface.withValues(alpha: 0.65),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ],
              if (updateState.installErrorMessage != null) ...[
                const SizedBox(height: 12),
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
            ],
          ),
        ),
      ),
      actions: [
        if (isBusy)
          TextButton(
            onPressed: stage == UpdateInstallStage.downloading
                ? () => ref.read(updateProvider.notifier).cancelDownload()
                : null,
            child: const Text('Cancelar descarga'),
          )
        else ...[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Más tarde'),
          ),
          if (release.htmlUrl.isNotEmpty)
            TextButton(
              onPressed: () {
                launchExternalReleaseUrl(context, release.htmlUrl);
              },
              child: const Text('Ver en GitHub'),
            ),
          if (canInApp)
            FilledButton.icon(
              onPressed: () {
                ref.read(updateProvider.notifier).downloadAndInstall();
              },
              icon: const Icon(Icons.system_update_outlined, size: 18),
              label: Text(
                switch (stage) {
                  UpdateInstallStage.readyToInstall => 'Instalar ahora',
                  UpdateInstallStage.needsPermission =>
                    'Abrir permiso e instalar',
                  UpdateInstallStage.failed => 'Reintentar descarga',
                  _ => 'Descargar e instalar',
                },
              ),
            )
          else
            FilledButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                launchExternalReleaseUrl(context, release.preferredDownloadUrl);
              },
              icon: Icon(
                release.hasApkAsset
                    ? Icons.download_rounded
                    : Icons.open_in_new_rounded,
                size: 18,
              ),
              label: Text(
                release.hasApkAsset ? 'Descargar APK' : 'Abrir Release',
              ),
            ),
        ],
      ],
    );
  }
}
