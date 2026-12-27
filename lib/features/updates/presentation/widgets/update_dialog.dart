import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/utils/formatters.dart';
import '../../domain/entities/app_release.dart';
import '../../domain/entities/semantic_version.dart';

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
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final colors = theme.colorScheme;
      final hasApk =
          release.apkDownloadUrl != null && release.apkDownloadUrl!.isNotEmpty;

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
                Text(
                  'Versión instalada: ${currentVersion.display}'
                  '${release.publishedAt != null ? ' · Publicada el ${AppFormatters.formatShortDate(release.publishedAt!)}' : ''}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurface.withValues(alpha: 0.68),
                  ),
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
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Más tarde'),
          ),
          if (hasApk && release.htmlUrl.isNotEmpty)
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                launchExternalReleaseUrl(context, release.htmlUrl);
              },
              child: const Text('Ver en GitHub'),
            ),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(ctx).pop();
              launchExternalReleaseUrl(context, release.preferredDownloadUrl);
            },
            icon: Icon(
              hasApk ? Icons.download_rounded : Icons.open_in_new_rounded,
              size: 18,
            ),
            label: Text(hasApk ? 'Descargar APK' : 'Abrir Release'),
          ),
        ],
      );
    },
  );
}
