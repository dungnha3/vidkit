import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final notificationServiceProvider = Provider<NotificationService>(
  (_) => NotificationService(),
);

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) return;

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings(
          '@mipmap/ic_launcher',
        ); // Ensure you have this icon or change it
    const DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings(
          requestAlertPermission: false,
          requestSoundPermission: false,
          requestBadgePermission: false,
        );

    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsDarwin,
        );

    await _flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        // Handle notification tap
        // We will broadcast or handle navigation here
      },
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    _isInitialized = true;
  }

  Future<bool> areNotificationsAllowed() async {
    if (Platform.isAndroid) {
      final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
          _flutterLocalNotificationsPlugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();

      return await androidImplementation?.areNotificationsEnabled() ?? true;
    }
    if (Platform.isIOS) {
      final iosImplementation = _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      final settings = await iosImplementation?.checkPermissions();
      return settings?.isEnabled ?? false;
    }
    return true;
  }

  Future<bool> requestPermissions() async {
    if (Platform.isAndroid) {
      final androidImplementation = _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await androidImplementation?.requestNotificationsPermission() ??
          true;
    }
    if (Platform.isIOS) {
      final iosImplementation = _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      return await iosImplementation?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    return true;
  }

  Future<void> showPersistentNotification({
    required List<String> activeDownloads,
  }) async {
    // Determine the progress text
    String progressText = 'Không có tải xuống nào';
    if (activeDownloads.isNotEmpty) {
      progressText = 'Đang tải: ${activeDownloads.take(3).join(', ')}';
      if (activeDownloads.length > 3) {
        progressText += ' và ${activeDownloads.length - 3} tệp khác';
      }
    }

    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'persistent_channel', // channelId
          'Thao tác nhanh', // channelName
          channelDescription: 'Thông báo thao tác nhanh và tiến trình',
          importance: Importance
              .low, // Low importance so it doesn't pop up and make sound
          priority: Priority.low,
          ongoing: true, // Cannot be dismissed
          autoCancel: false,
          showWhen: false,
          actions: <AndroidNotificationAction>[
            AndroidNotificationAction('action_browser', 'Trình duyệt'),
            AndroidNotificationAction('action_download', 'Tải xuống'),
            AndroidNotificationAction('action_files', 'Thư mục'),
          ],
        );

    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );

    await _flutterLocalNotificationsPlugin.show(
      0, // notificationId
      'VidKit - Video Downloader & Tool',
      progressText,
      platformChannelSpecifics,
    );
  }

  Future<void> cancelPersistentNotification() async {
    await _flutterLocalNotificationsPlugin.cancel(0);
  }

  Future<void> showCompletionNotification(String title, String body) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'completion_channel',
          'Hoàn tất',
          channelDescription: 'Thông báo khi tải hoặc xử lý xong',
          importance: Importance.high,
          priority: Priority.high,
        );

    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );

    await _flutterLocalNotificationsPlugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      platformChannelSpecifics,
    );
  }
}

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse notificationResponse) {
  // Handle background tap
  // We can't navigate directly from isolate, but can save state or use a port
}
