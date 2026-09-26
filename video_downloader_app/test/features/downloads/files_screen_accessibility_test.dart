import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/downloads/files_screen.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

import '../../helpers/pump_app.dart';

class _ProSubscriptionNotifier extends SubscriptionNotifier {
  @override
  SubscriptionState build() => const SubscriptionState(isPro: true);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('files-screen-');
    addTearDown(() => root.delete(recursive: true));
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => root.path,
        );
  });

  testWidgets('localizes and labels the empty Files browsing surface', (
    tester,
  ) async {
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
    await tester.pumpAndSettle();

    expect(find.text('Library'), findsOneWidget);
    expect(find.text('No downloaded files yet'), findsOneWidget);
    expect(find.byTooltip('Open secure vault'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('library-shortcut-vault')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('library-shortcut-playlists')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('library-shortcut-device')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('library-filter-all')), findsOneWidget);
    expect(find.byKey(const ValueKey('library-filter-video')), findsOneWidget);
    expect(find.byKey(const ValueKey('library-filter-audio')), findsOneWidget);
    expect(find.byTooltip('Refresh files'), findsOneWidget);
    expect(find.text('Thư viện'), findsNothing);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Videos'), findsOneWidget);
    expect(find.text('Audio (MP3)'), findsOneWidget);
    expect(find.text('Playlists'), findsOneWidget);
    expect(find.text('Media on this device'), findsOneWidget);
    expect(find.byTooltip('Settings'), findsOneWidget);
  });

  testWidgets('uses the active theme and does not overflow at 200% text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final scheme = ColorScheme.fromSeed(
      seedColor: Colors.indigo,
      brightness: Brightness.light,
    );
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: ProviderScope(
          overrides: [
            subscriptionProvider.overrideWith(_ProSubscriptionNotifier.new),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: ThemeData(colorScheme: scheme),
            home: FilesScreen(
              loadDirectories: () async => [root],
              thumbnailPathFor: (_) async => null,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      Theme.of(tester.element(find.byType(Scaffold))).scaffoldBackgroundColor,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('localizes file actions and identifies the destructive target', (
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
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('clip.mp4'), findsOneWidget);

    await tester.tap(find.byTooltip('Options for clip.mp4'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Play video'), findsOneWidget);
    expect(find.text('Extract audio (M4A)'), findsOneWidget);
    expect(find.text('Move to secure vault'), findsOneWidget);
    expect(find.text('Rename file'), findsOneWidget);
    expect(find.text('Share file'), findsOneWidget);
    expect(find.text('Delete file'), findsOneWidget);

    await tester.drag(
      find.byType(SingleChildScrollView).last,
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete file'));
    await tester.pumpAndSettle();
    expect(find.text('Delete clip.mp4?'), findsOneWidget);
    expect(
      find.text('This permanently removes clip.mp4 from this device.'),
      findsOneWidget,
    );
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(
      File('${root.path}${Platform.pathSeparator}clip.mp4').existsSync(),
      isTrue,
    );
  });

  testWidgets('file actions use the approved sheet and dialog treatment', (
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
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.byTooltip('Options for clip.mp4'));
    await tester.pumpAndSettle();

    final bottomSheet = tester.widget<BottomSheet>(find.byType(BottomSheet));
    final shape = bottomSheet.shape! as RoundedRectangleBorder;
    final radius = shape.borderRadius as BorderRadius;
    expect(radius.topLeft.x, UiSpacing.content);
    expect(find.byTooltip('Close'), findsOneWidget);
    expect(
      tester.getSize(find.bySemanticsLabel('Play video')).height,
      greaterThanOrEqualTo(48),
    );

    await tester.ensureVisible(find.text('Delete file'));
    await tester.tap(find.text('Delete file'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Delete'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Options for clip.mp4'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Rename file'));
    await tester.tap(find.text('Rename file'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Rename'), findsOneWidget);
  });

  testWidgets('file actions remain usable at 200% text on a narrow screen', (
    tester,
  ) async {
    await tester.runAsync(
      () => File(
        '${root.path}${Platform.pathSeparator}clip.mp4',
      ).writeAsBytes([1]),
    );
    tester.view.physicalSize = const Size(640, 1200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: ProviderScope(
          overrides: [
            subscriptionProvider.overrideWith(_ProSubscriptionNotifier.new),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: FilesScreen(
              loadDirectories: () async => [root],
              thumbnailPathFor: (_) async => null,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('clip.mp4'), findsOneWidget);
    await tester.tap(find.byTooltip('Options for clip.mp4'));
    await tester.pumpAndSettle();
    expect(find.text('Play video'), findsOneWidget);
    expect(find.text('Delete file'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('replaces audio extraction progress with localized success', (
    tester,
  ) async {
    final source = File('${root.path}${Platform.pathSeparator}clip.mp4');
    await tester.runAsync(() => source.writeAsBytes([1]));
    final extraction = Completer<String?>();
    String? requestedPath;

    await tester.pumpApp(
      FilesScreen(
        loadDirectories: () async => [root],
        thumbnailPathFor: (_) async => null,
        extractAudio: (path) {
          requestedPath = path.path;
          return extraction.future;
        },
      ),
      locale: const Locale('en'),
      overrides: [
        subscriptionProvider.overrideWith(_ProSubscriptionNotifier.new),
      ],
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byTooltip('Options for clip.mp4'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Extract audio (M4A)'));
    await tester.pump();

    expect(requestedPath, source.path);
    expect(find.text('Extracting audio from clip.mp4…'), findsOneWidget);

    extraction.complete('${root.path}${Platform.pathSeparator}clip.m4a');
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Extracting audio from clip.mp4…'), findsNothing);
    expect(find.text('Audio saved as clip.m4a.'), findsOneWidget);
  });

  testWidgets('replaces audio extraction progress when the extractor throws', (
    tester,
  ) async {
    final source = File('${root.path}${Platform.pathSeparator}clip.mp4');
    await tester.runAsync(() => source.writeAsBytes([1]));

    await tester.pumpApp(
      FilesScreen(
        loadDirectories: () async => [root],
        thumbnailPathFor: (_) async => null,
        extractAudio: (_) async => throw StateError('conversion failed'),
      ),
      locale: const Locale('en'),
      overrides: [
        subscriptionProvider.overrideWith(_ProSubscriptionNotifier.new),
      ],
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byTooltip('Options for clip.mp4'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Extract audio (M4A)'));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Extracting audio from clip.mp4…'), findsNothing);
    expect(find.text('Audio extraction failed. Try again.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('localizes and validates Vault PIN setup with the active theme', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final scheme = ColorScheme.fromSeed(
      seedColor: Colors.teal,
      brightness: Brightness.light,
    );
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: ProviderScope(
          overrides: [
            subscriptionProvider.overrideWith(_ProSubscriptionNotifier.new),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: ThemeData(colorScheme: scheme),
            home: FilesScreen(
              loadDirectories: () async => [root],
              thumbnailPathFor: (_) async => null,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open secure vault'));
    await tester.pumpAndSettle();

    expect(find.text('Set up secure vault PIN'), findsOneWidget);
    expect(
      find.text('Create a 4-digit PIN to protect your private videos.'),
      findsOneWidget,
    );
    expect(find.text('Primary PIN'), findsOneWidget);
    expect(
      find.text(
        'Optional: a decoy PIN opens an empty vault if someone forces you to unlock it.',
      ),
      findsOneWidget,
    );
    expect(find.text('Decoy PIN (opens an empty vault)'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Create PIN'), findsOneWidget);
    expect(
      tester.widget<AlertDialog>(find.byType(AlertDialog)).backgroundColor,
      scheme.surfaceContainerHigh,
    );

    await tester.enterText(find.byType(TextField).first, '123');
    await tester.tap(find.text('Create PIN'));
    await tester.pump();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Enter exactly 4 digits.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '1234');
    await tester.enterText(find.byType(TextField).last, '123');
    await tester.tap(find.text('Create PIN'));
    await tester.pump();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      find.text('Enter 4 digits or leave the decoy PIN blank.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('localizes the existing Vault PIN access dialog', (tester) async {
    FlutterSecureStorage.setMockInitialValues({
      'vault_pin_hash': 'configured-for-display-test',
    });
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
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open secure vault'));
    await tester.pumpAndSettle();

    expect(find.text('Enter secure vault PIN'), findsOneWidget);
    expect(
      find.text('Enter your PIN to open the secure vault.'),
      findsOneWidget,
    );
    expect(find.text('PIN'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Open vault'), findsOneWidget);
    expect(
      find.textContaining('PIN Giả lập', findRichText: true),
      findsNothing,
    );
  });

  testWidgets(
    'emergency wipe dialog preserves cancel and explicit confirmation',
    (tester) async {
      tester.view.physicalSize = const Size(640, 1200);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var confirmed = false;
      final scheme = ColorScheme.fromSeed(
        seedColor: Colors.deepPurple,
        brightness: Brightness.light,
      );
      late BuildContext pageContext;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: ThemeData(colorScheme: scheme),
            home: Builder(
              builder: (context) {
                pageContext = context;
                return const Scaffold(body: SizedBox.expand());
              },
            ),
          ),
        ),
      );

      Future<void> openDialog() async {
        showDialog<void>(
          context: pageContext,
          barrierDismissible: false,
          builder: (dialogContext) => VaultEmergencyWipeDialog(
            onCancel: () => Navigator.of(dialogContext).pop(),
            onConfirm: () {
              confirmed = true;
              Navigator.of(dialogContext).pop();
            },
          ),
        );
        await tester.pumpAndSettle();
      }

      await openDialog();
      expect(find.text('Secure vault locked'), findsOneWidget);
      expect(find.text('Too many incorrect PIN attempts.'), findsOneWidget);
      expect(
        find.text(
          'You can wait for the lockout to end, or permanently erase every file and PIN in the secure vault to reset it. This cannot be undone.',
        ),
        findsOneWidget,
      );
      expect(
        tester.widget<AlertDialog>(find.byType(AlertDialog)).backgroundColor,
        scheme.surfaceContainerHigh,
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(confirmed, isFalse);
      expect(find.byType(AlertDialog), findsNothing);

      await openDialog();
      await tester.tap(find.text('Erase vault data'));
      await tester.pumpAndSettle();
      expect(confirmed, isTrue);
      expect(find.byType(AlertDialog), findsNothing);
    },
  );

  testWidgets('Vault move confirmation remains usable at 200% text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var confirmed = false;
    final scheme = ColorScheme.fromSeed(seedColor: Colors.blueGrey);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(colorScheme: scheme),
          home: Scaffold(
            body: VaultMoveConfirmationDialog(
              filename: 'test.mp4',
              onCancel: () {},
              onConfirm: () => confirmed = true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Move to Vault'), findsOneWidget);
    expect(
      find.text(
        'Moving to Vault encrypts this file and removes its public copy from Files.',
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<AlertDialog>(find.byType(AlertDialog)).backgroundColor,
      scheme.surfaceContainerHigh,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Move'));
    expect(confirmed, isTrue);
  });

  testWidgets('Vault move cancel and denied auth never invoke the mover', (
    tester,
  ) async {
    final source = File('${root.path}${Platform.pathSeparator}clip.mp4');
    await tester.runAsync(() => source.writeAsBytes([1]));
    var authenticationAttempts = 0;
    var moveAttempts = 0;

    await tester.pumpApp(
      FilesScreen(
        loadDirectories: () async => [root],
        thumbnailPathFor: (_) async => null,
        hasVaultPin: () async => true,
        authenticateVaultMove: (_) async {
          authenticationAttempts++;
          return false;
        },
        moveToVault: (_) async => moveAttempts++,
      ),
      locale: const Locale('en'),
      overrides: [
        subscriptionProvider.overrideWith(_ProSubscriptionNotifier.new),
      ],
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.byTooltip('Options for clip.mp4'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move to secure vault'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(authenticationAttempts, 0);
    expect(moveAttempts, 0);

    await tester.tap(find.byTooltip('Options for clip.mp4'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move to secure vault'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(authenticationAttempts, 1);
    expect(moveAttempts, 0);
  });

  testWidgets('authorized Vault move replaces progress with success', (
    tester,
  ) async {
    final source = File('${root.path}${Platform.pathSeparator}clip.mp4');
    await tester.runAsync(() => source.writeAsBytes([1]));
    final move = Completer<void>();
    String? movedPath;

    await tester.pumpApp(
      FilesScreen(
        loadDirectories: () async => [root],
        thumbnailPathFor: (_) async => null,
        hasVaultPin: () async => true,
        authenticateVaultMove: (_) async => true,
        moveToVault: (file) {
          movedPath = file.path;
          return move.future;
        },
      ),
      locale: const Locale('en'),
      overrides: [
        subscriptionProvider.overrideWith(_ProSubscriptionNotifier.new),
      ],
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byTooltip('Options for clip.mp4'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move to secure vault'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(movedPath, source.path);
    expect(
      find.bySemanticsLabel('Encrypting and moving clip.mp4 to Vault'),
      findsOneWidget,
    );

    move.complete();
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('File moved to Vault successfully.'), findsOneWidget);
  });

  testWidgets('failed Vault move dismisses progress and explains failure', (
    tester,
  ) async {
    final source = File('${root.path}${Platform.pathSeparator}clip.mp4');
    await tester.runAsync(() => source.writeAsBytes([1]));

    await tester.pumpApp(
      FilesScreen(
        loadDirectories: () async => [root],
        thumbnailPathFor: (_) async => null,
        hasVaultPin: () async => true,
        authenticateVaultMove: (_) async => true,
        moveToVault: (_) async => throw FileSystemException('move failed'),
      ),
      locale: const Locale('en'),
      overrides: [
        subscriptionProvider.overrideWith(_ProSubscriptionNotifier.new),
      ],
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byTooltip('Options for clip.mp4'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move to secure vault'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move'));
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('The file could not be moved.'), findsOneWidget);
  });
}
