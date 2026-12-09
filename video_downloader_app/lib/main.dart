import 'dart:async';
import 'dart:io';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_downloader_app/app.dart';
import 'package:video_downloader_app/config/env_config.dart';
import 'package:video_downloader_app/features/browser/providers/adblock_provider.dart';
import 'package:video_downloader_app/features/settings/providers/settings_providers.dart';
import 'package:video_downloader_app/firebase_options.dart';
import 'package:video_downloader_app/services/ad_service.dart';
import 'package:video_downloader_app/services/analytics_service.dart';
import 'package:video_downloader_app/services/vault_security_service.dart';
import 'package:video_downloader_app/services/vault_service.dart';
import 'package:video_downloader_app/services/notification_service.dart';
import 'package:video_downloader_app/services/file_mutation_coordinator.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

bool _fontLicensesRegistered = false;

/// Registers SIL OFL 1.1 attribution entries for bundled typography assets
/// so [showLicensePage] displays font licenses alongside Dart dependencies.
void registerBundledFontLicenses() {
  if (_fontLicensesRegistered) return;
  _fontLicensesRegistered = true;
  const bundledFonts = <String, String>{
    'Inter': 'assets/fonts/OFL-Inter.txt',
    'JetBrains Mono': 'assets/fonts/OFL-JetBrainsMono.txt',
    'Sora': 'assets/fonts/OFL-Sora.txt',
  };
  LicenseRegistry.addLicense(() async* {
    for (final entry in bundledFonts.entries) {
      final text = await rootBundle.loadString(entry.value);
      yield LicenseEntryWithLineBreaks(<String>[entry.key], text);
    }
  });
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kReleaseMode) {
    debugPrint = (String? message, {int? wrapWidth}) {};
  }
  registerBundledFontLicenses();

  if (!kIsWeb) {
    // Clean up any stale plaintext files, temp cache, and interrupted vault staging files
    try {
      await VaultService.cleanupStalePlaintextAndStagingFiles();
    } catch (e) {
      debugPrint('Error cleaning up stale vault plaintext files: $e');
    }

    try {
      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
        final files = tempDir.listSync();
        for (final file in files) {
          if (file is File) {
            final name = file.uri.pathSegments.last;
            if (name.startsWith('temp_') || name.startsWith('dec_')) {
              await file.delete();
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error cleaning up temp cache: $e');
    }
  }

  // Print environment config
  EnvConfig.instance.validateReleaseConfiguration();
  EnvConfig.instance.printConfig();

  try {
    if (!kIsWeb) {
      MediaKit.ensureInitialized();
      FlutterForegroundTask.initCommunicationPort();
    }

    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'video_download_foreground',
        channelName: 'Background Download',
        channelDescription: 'Keeps download active in the background',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: true,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(5000),
        autoRunOnBoot: false,
        allowWakeLock: true,
        allowWifiLock: true,
      ),
    );

    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    final webRecaptchaKey = EnvConfig.instance.recaptchaV3SiteKey;
    if (!kIsWeb || webRecaptchaKey.isNotEmpty) {
      await FirebaseAppCheck.instance.activate(
        providerWeb: kIsWeb ? ReCaptchaV3Provider(webRecaptchaKey) : null,
      );
    }

    await AnalyticsService.instance.initialize();

    if (!kIsWeb) {
      FlutterError.onError =
          FirebaseCrashlytics.instance.recordFlutterFatalError;
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
    }
  } catch (e) {
    debugPrint('Initialization error: $e');
  }

  final container = ProviderContainer();

  if (!kIsWeb) {
    // Replay only journal-confirmed metadata before library views are created.
    await container.read(fileMutationCoordinatorProvider).recoverPending();
  }

  // Reconcile paid access from RevenueCat at startup; local state never grants it.
  unawaited(
    container.read(purchaseServiceProvider).initialize().catchError((Object e) {
      debugPrint('Purchase initialization error: $e');
    }),
  );

  // Start AdBlocker initialization in background to speed up startup
  unawaited(
    container.read(adBlockManagerProvider).initialize().catchError((Object e) {
      debugPrint('AdBlocker initialization error: $e');
    }),
  );

  if (!kIsWeb) {
    // Initialize Ad Service in background (AdMob is Android/iOS only)
    unawaited(
      AdService.instance.initialize().catchError((Object e) {
        debugPrint('Ad Service initialization error: $e');
      }),
    );

    await NotificationService().initialize();

    // Initialize Vault Security Service before UI starts to prevent lockout bypass race
    try {
      VaultSecurityService.enableAutoLockTimer = true;
      await VaultSecurityService.instance.initialize();
    } catch (e) {
      debugPrint('Vault Security initialization error: $e');
    }
  }

  runApp(UncontrolledProviderScope(container: container, child: const MyApp()));
}

