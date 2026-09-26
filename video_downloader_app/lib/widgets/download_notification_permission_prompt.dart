import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/features/settings/providers/app_settings_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/notification_service.dart';

class DownloadNotificationPermissionPrompt {
  const DownloadNotificationPermissionPrompt._();

  static Future<bool> request(BuildContext context, WidgetRef ref) async {
    final service = ref.read(notificationServiceProvider);
    try {
      if (await service.areNotificationsAllowed()) return true;
    } catch (_) {
      return false;
    }
    if (!context.mounted) return false;

    final l10n = AppLocalizations.of(context)!;
    final shouldRequest = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: Text(l10n.notificationPermissionTitle),
        content: Text(l10n.notificationPermissionDescription),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
            child: Text(l10n.notificationPermissionNotNow),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            child: Text(l10n.notificationPermissionContinue),
          ),
        ],
      ),
    );
    if (shouldRequest != true) return false;
    try {
      return await service.requestPermissions();
    } catch (_) {
      return false;
    }
  }

  static Future<void> prepareForDownload(
    BuildContext context,
    WidgetRef ref,
  ) async {
    if (!ref.read(persistentNotificationEnabledProvider)) return;
    try {
      final granted = await request(context, ref);
      if (!granted) {
        try {
          await ref
              .read(persistentNotificationEnabledProvider.notifier)
              .toggle(false);
        } catch (_) {
          // Setting write failure should never block download preparation
        }
      }
    } catch (_) {
      // Notification permission request failure should never block download preparation
    }
  }
}
