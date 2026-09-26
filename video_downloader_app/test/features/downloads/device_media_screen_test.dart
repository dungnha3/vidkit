import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/downloads/device_media_screen.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

import '../../helpers/pump_app.dart';

const _photoManagerChannel = MethodChannel('com.fluttercandies/photo_manager');

void _mockPhotoManager({required int permissionState}) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_photoManagerChannel, (call) async {
        switch (call.method) {
          case 'requestPermissionExtend':
            return permissionState;
          case 'getAssetPathList':
            return <String, dynamic>{'data': <dynamic>[]};
          case 'openSetting':
            return null;
          default:
            throw MissingPluginException(call.method);
        }
      });
}

Future<void> _pumpScreen(WidgetTester tester) {
  return tester.pumpApp(
    Theme(
      data: AppTheme.dark,
      child: const MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(2)),
        child: DeviceMediaScreen(),
      ),
    ),
    locale: const Locale('en'),
  );
}

void main() {
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_photoManagerChannel, null);
  });

  testWidgets(
    'empty device library is localized and scroll-safe at 200% text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      _mockPhotoManager(permissionState: 3);

      await _pumpScreen(tester);
      await tester.pumpAndSettle();

      expect(find.text('Media on this device'), findsOneWidget);
      expect(find.text('No videos found on this device'), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(find.textContaining('thiết bị'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('permission denial uses a theme-aware localized state', (
    tester,
  ) async {
    _mockPhotoManager(permissionState: 2);

    await _pumpScreen(tester);
    await tester.pumpAndSettle();

    final message = find.text('Video access is unavailable');
    expect(message, findsOneWidget);
    expect(
      tester.widget<Text>(message).style?.color,
      AppTheme.dark.colorScheme.onSurfaceVariant,
    );
    expect(tester.takeException(), isNull);
  });
}
