import 'dart:async';
import 'dart:io';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_downloader/flutter_downloader.dart' hide DownloadTask;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_downloader_app/app.dart';
import 'package:video_downloader_app/config/env_config.dart';
import 'package:video_downloader_app/features/browser/providers/adblock_provider.dart';
import 'package:video_downloader_app/firebase_options.dart';
import 'package:video_downloader_app/services/ad_service.dart';
import 'package:video_downloader_app/services/analytics_service.dart';
import 'package:video_downloader_app/services/vault_security_service.dart';
import 'package:video_downloader_app/services/notification_service.dart';
import 'package:workmanager/workmanager.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      WidgetsFlutterBinding.ensureInitialized();
      await FlutterDownloader.initialize();
      final tasks = await FlutterDownloader.loadTasks();
      if (tasks != null) {
        for (final t in tasks) {
          if (t.status == DownloadTaskStatus.failed ||
              t.status == DownloadTaskStatus.paused) {
            await FlutterDownloader.resume(taskId: t.taskId);
          }
        }
      }
    } catch (e, st) {
      debugPrint('Swallowed error in ${e.runtimeType}: $e\n$st');
    }
    return Future.value(true);
  });
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kIsWeb) {
    // Clean up any remaining temp files in cache directory from previous sessions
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

  // Load environment variables
  try {
    await dotenv.load();
  } catch (e) {
    debugPrint('Could not load .env: $e');
  }

  // Print environment config
  EnvConfig.instance.validateReleaseConfiguration();
  EnvConfig.instance.printConfig();

  try {
    if (!kIsWeb) MediaKit.ensureInitialized();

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

    await FirebaseAppCheck.instance.activate(
      webProvider: kIsWeb
          ? ReCaptchaV3Provider(EnvConfig.instance.recaptchaV3SiteKey)
          : null,
    );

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

  // Start AdBlocker initialization in background to speed up startup
  unawaited(
    container.read(adBlockManagerProvider).initialize().catchError((e) {
      debugPrint('AdBlocker initialization error: $e');
    }),
  );

  if (!kIsWeb) {
    // Initialize Ad Service in background (AdMob is Android/iOS only)
    unawaited(
      AdService.instance.initialize().catchError((e) {
        debugPrint('Ad Service initialization error: $e');
      }),
    );

    // Initialize flutter_downloader (must be before runApp, native only)
    await NotificationService().initialize();
    await NotificationService().requestPermissions();
    await FlutterDownloader.initialize(debug: kDebugMode);

    // Initialize Workmanager for automatic retry/resume downloads when connection restored
    try {
      await Workmanager().initialize(
        callbackDispatcher,
        isInDebugMode: kDebugMode,
      );
      await Workmanager().registerPeriodicTask(
        '1',
        'autoResumeFailedDownloads',
        frequency: const Duration(minutes: 15),
        constraints: Constraints(networkType: NetworkType.connected),
      );
    } catch (e) {
      debugPrint('Workmanager initialization error: $e');
    }

    // Initialize Vault Security Service in background
    unawaited(
      VaultSecurityService.instance.initialize().catchError((e) {
        debugPrint('Vault Security initialization error: $e');
      }),
    );
  }

  runApp(UncontrolledProviderScope(container: container, child: const MyApp()));
}
