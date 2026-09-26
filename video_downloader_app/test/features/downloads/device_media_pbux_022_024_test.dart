import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:video_downloader_app/features/downloads/device_media_screen.dart';

import '../../helpers/pump_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('stale permission result cannot restore access after a newer denial', (tester) async {
    final first = Completer<PermissionState>();
    var requests = 0;
    var queries = 0;
    await tester.pumpApp(DeviceMediaScreen(
      requestPermission: () => requests++ == 0 ? first.future : Future.value(PermissionState.denied),
      loadAssetPaths: () async { queries++; return const []; },
    ));
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Video access is unavailable'), findsOneWidget);
    first.complete(PermissionState.authorized);
    await tester.pumpAndSettle();
    expect(find.text('Video access is unavailable'), findsOneWidget);
    expect(queries, 0);
  });

  testWidgets('denial offers settings and retry, then reloads on resume', (
    tester,
  ) async {
    var requestCount = 0;
    var openSettingsCount = 0;
    var authorized = false;
    await tester.pumpApp(
      DeviceMediaScreen(
        requestPermission: () async {
          requestCount++;
          return authorized
              ? PermissionState.authorized
              : PermissionState.denied;
        },
        loadAssetPaths: () async => const [],
        openSettings: () async => openSettingsCount++,
      ),
      locale: const Locale('en'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Video access is unavailable'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Open Settings'), findsOneWidget);
    expect(openSettingsCount, 0);

    await tester.tap(find.text('Open Settings'));
    await tester.pump();
    expect(openSettingsCount, 1);

    authorized = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(requestCount, 2);
    expect(find.text('No videos found on this device'), findsOneWidget);
  });

  testWidgets('asset query failure is distinct and retryable', (tester) async {
    var shouldFail = true;
    await tester.pumpApp(
      DeviceMediaScreen(
        requestPermission: () async => PermissionState.authorized,
        loadAssetPaths: () async {
          if (shouldFail) throw StateError('asset query failed');
          return const [];
        },
      ),
      locale: const Locale('en'),
    );
    await tester.pumpAndSettle();

    expect(find.text("Couldn't load videos from this device."), findsOneWidget);
    expect(find.text('No videos found on this device'), findsNothing);
    expect(find.text('Retry'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('No videos found on this device'), findsOneWidget);
  });

  testWidgets('load-more requests the next page once and reaches the end', (
    tester,
  ) async {
    final asset = AssetEntity(
      id: 'asset-1',
      typeInt: 2,
      width: 1920,
      height: 1080,
      title: 'Video 1',
    );
    final requestedPages = <int>[];
    await tester.pumpApp(
      DeviceMediaScreen(
        requestPermission: () async => PermissionState.authorized,
        loadAssetPaths: () async => const [],
        pageSize: 1,
        loadAssetPage: (page, size) async {
          requestedPages.add(page);
          return page == 0 ? [asset] : const [];
        },
      ),
      locale: const Locale('en'),
    );
    await tester.pumpAndSettle();

    expect(requestedPages, [0]);
    expect(find.byKey(const ValueKey('device-media-load-more')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('device-media-load-more')));
    await tester.pumpAndSettle();

    expect(requestedPages, [0, 1]);
    expect(find.text('All available videos are loaded'), findsOneWidget);
  });
}
