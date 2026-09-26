import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/downloads/files_screen.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';

import '../../helpers/pump_app.dart';

class _ProSubscriptionNotifier extends SubscriptionNotifier {
  @override
  SubscriptionState build() => const SubscriptionState(isPro: true);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('files-state-');
    addTearDown(() => root.delete(recursive: true));
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => root.path,
        );
  });

  Future<void> pumpLoad(WidgetTester tester) async {
    await tester.pump();
    await tester.pump();
  }

  testWidgets('load failure is distinct from empty and retry recovers', (
    tester,
  ) async {
    var shouldFail = true;
    await tester.runAsync(
      () => File(
        '${root.path}${Platform.pathSeparator}clip.mp4',
      ).writeAsBytes([1]),
    );

    await tester.pumpApp(
      FilesScreen(
        loadDirectories: () async {
          if (shouldFail) throw const FileSystemException('directory failed');
          return [root];
        },
        thumbnailPathFor: (_) async => null,
      ),
      locale: const Locale('en'),
      overrides: [
        subscriptionProvider.overrideWith(_ProSubscriptionNotifier.new),
      ],
    );
    await pumpLoad(tester);

    expect(find.text("Couldn't load your downloaded files."), findsOneWidget);
    expect(find.text('No downloaded files yet'), findsNothing);
    expect(find.text('Retry'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Retry'));
    await pumpLoad(tester);

    expect(find.byIcon(Icons.video_library), findsOneWidget);
    expect(find.text("Couldn't load your downloaded files."), findsNothing);
  });

  testWidgets('filtered-empty explains the selected type and returns to All', (
    tester,
  ) async {
    await tester.runAsync(
      () => File(
        '${root.path}${Platform.pathSeparator}clip.mp4',
      ).writeAsBytes([1]),
    );

    await tester.pumpApp(
      FilesScreen(
        loadDirectories: () async => [root],
        thumbnailPathFor: (_) async => null,
      ),
      locale: const Locale('en'),
      overrides: [
        subscriptionProvider.overrideWith(_ProSubscriptionNotifier.new),
      ],
    );
    await pumpLoad(tester);

    await tester.tap(find.byKey(const ValueKey('library-filter-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('library-filter-audio')));
    await tester.pump();

    expect(find.text('No Audio files match this filter.'), findsOneWidget);
    expect(find.text('No downloaded files yet'), findsNothing);
    expect(find.text('Show all files'), findsOneWidget);

    await tester.tap(find.text('Show all files'));
    await tester.pump();

    expect(find.byIcon(Icons.video_library), findsOneWidget);
    expect(find.text('No Audio files match this filter.'), findsNothing);
  });
}
