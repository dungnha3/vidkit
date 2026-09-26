import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';

typedef BatteryPlatformCheck = bool Function();
typedef BatteryExemptionCheck = Future<bool> Function();
typedef OpenBatterySettings = Future<void> Function();

enum BatteryOptimizationAction { alreadyEnabled, settingsOpened, unsupported }

bool _isAndroidPlatform() =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

class BatteryOptimizationService {
  BatteryOptimizationService({
    BatteryPlatformCheck? isPlatformSupported,
    BatteryExemptionCheck? readIsIgnoringOptimizations,
    OpenBatterySettings? openBatterySettings,
  }) : _isPlatformSupported = isPlatformSupported ?? _isAndroidPlatform,
       _readIsIgnoringOptimizations =
           readIsIgnoringOptimizations ?? _readPlatformExemption,
       _openBatterySettings = openBatterySettings ?? _openPlatformSettings;

  static final BatteryOptimizationService instance =
      BatteryOptimizationService();
  static const _channel = MethodChannel(
    'com.example.video_downloader_app/battery_optimization',
  );
  static const _dialogShownKey = 'battery_dialog_shown';

  final BatteryPlatformCheck _isPlatformSupported;
  final BatteryExemptionCheck _readIsIgnoringOptimizations;
  final OpenBatterySettings _openBatterySettings;

  static Future<bool> _readPlatformExemption() async {
    return await _channel.invokeMethod<bool>(
          'isIgnoringBatteryOptimizations',
        ) ??
        false;
  }

  static Future<void> _openPlatformSettings() {
    return _channel.invokeMethod<void>('openBatteryOptimizationSettings');
  }

  Future<BatteryOptimizationAction> openSettingsIfNeeded() async {
    if (!_isPlatformSupported()) {
      return BatteryOptimizationAction.unsupported;
    }
    if (await _readIsIgnoringOptimizations()) {
      return BatteryOptimizationAction.alreadyEnabled;
    }
    await _openBatterySettings();
    return BatteryOptimizationAction.settingsOpened;
  }

  Future<void> showDialogIfNeeded(
    BuildContext context, {
    int? fileSizeMb,
  }) async {
    if (!_isPlatformSupported() || fileSizeMb == null || fileSizeMb <= 100) {
      return;
    }

    final preferences = await SharedPreferences.getInstance();
    if (preferences.getBool(_dialogShownKey) ?? false) return;
    if (await _readIsIgnoringOptimizations()) return;
    if (!context.mounted) return;

    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surface,
        surfaceTintColor: colors.surfaceTint,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        scrollable: true,
        title: Text(l10n.batteryOptimizationDialogTitle),
        content: Text(
          l10n.batteryOptimizationDialogDescription,
          style: TextStyle(color: colors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.batteryOptimizationNotNow),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () async {
              Navigator.pop(dialogContext);
              try {
                final result = await openSettingsIfNeeded();
                if (!context.mounted) return;
                final message = switch (result) {
                  BatteryOptimizationAction.alreadyEnabled =>
                    l10n.batteryOptimizationAlreadyEnabled,
                  BatteryOptimizationAction.settingsOpened =>
                    l10n.batteryOptimizationSettingsOpened,
                  BatteryOptimizationAction.unsupported =>
                    l10n.batteryOptimizationUnsupported,
                };
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(message)));
              } catch (_) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.batteryOptimizationOpenFailed)),
                );
              }
            },
            child: Text(l10n.batteryOptimizationOpenSettings),
          ),
        ],
      ),
    );
    await preferences.setBool(_dialogShownKey, true);
  }
}

final batteryOptimizationServiceProvider = Provider<BatteryOptimizationService>(
  (_) => BatteryOptimizationService.instance,
);
