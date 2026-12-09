import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/app.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/features/security/vault_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/vault_security_service.dart';
import 'package:video_downloader_app/services/vault_service.dart';

class _EmptyDownloadsNotifier extends DownloadsListNotifier {
  @override
  List<DownloadTask> build() => const [];
}

class _TestParentScreen extends StatefulWidget {
  const _TestParentScreen();

  @override
  State<_TestParentScreen> createState() => _TestParentScreenState();
}

class _TestParentScreenState extends State<_TestParentScreen> {
  int localStateCounter = 42;
  String lastStatus = 'initial';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Files Screen Test Double')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Counter: $localStateCounter'),
            Text('Status: $lastStatus'),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context, rootNavigator: true)
                    .pushNamed('/vault')
                    .then((_) {
                  if (mounted) {
                    setState(() {
                      lastStatus = 'returned_from_vault';
                    });
                  }
                });
              },
              child: const Text('Open Vault'),
            ),
          ],
        ),
      ),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('vault_pbux_004_test_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall methodCall) async {
        return tempDir.path;
      },
    );
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    VaultAccessController.instance.lock();
    VaultSecurityService.instance.resetForTesting();
  });

  tearDown(() async {
    VaultAccessController.instance.lock();
    VaultSecurityService.instance.resetForTesting();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      null,
    );
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('PBUX-004 Vault Route Guard Denial/Cancellation Return', () {
    test('onGenerateAppRoute resolves /vault route with route settings', () {
      final route = onGenerateAppRoute(const RouteSettings(name: '/vault'));
      expect(route, isA<MaterialPageRoute<dynamic>>());
      expect(route!.settings.name, equals('/vault'));
    });

    testWidgets(
      'unsuccessful authorization pops /vault route and preserves existing shell and screen state',
      (tester) async {
        // Vault is locked by default in setUp
        expect(VaultAccessController.instance.isUnlocked, isFalse);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              downloadsListProvider.overrideWith(_EmptyDownloadsNotifier.new),
            ],
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              onGenerateRoute: onGenerateAppRoute,
              home: const _TestParentScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Verify initial parent screen state
        expect(find.text('Files Screen Test Double'), findsOneWidget);
        expect(find.text('Counter: 42'), findsOneWidget);
        expect(find.text('Status: initial'), findsOneWidget);
        expect(find.byType(VaultScreen), findsNothing);

        // Tap Open Vault button to push /vault
        await tester.tap(find.text('Open Vault'));

        // Settle route navigation and denial return post-frame callback
        await tester.pumpAndSettle();

        // Must cleanly pop back to _TestParentScreen rather than replacing with a new MainShell
        expect(find.text('Files Screen Test Double'), findsOneWidget);
        expect(find.text('Counter: 42'), findsOneWidget);
        expect(find.text('Status: returned_from_vault'), findsOneWidget);
        expect(find.byType(VaultScreen), findsNothing);
        expect(find.byType(MainShell), findsNothing);
      },
    );

    testWidgets(
      'when /vault is the root route without parent (canPop is false), it falls back to MainShell',
      (tester) async {
        expect(VaultAccessController.instance.isUnlocked, isFalse);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              downloadsListProvider.overrideWith(_EmptyDownloadsNotifier.new),
            ],
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              onGenerateRoute: onGenerateAppRoute,
              initialRoute: '/vault',
            ),
          ),
        );

        // Let the post-frame callback execute pushReplacement
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));

        // Replaced route with MainShell
        expect(
          find.byType(MainShell, skipOffstage: false),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'successful authorization renders VaultScreen and back button pops cleanly to parent screen',
      (tester) async {
        await VaultService.initializePin('1234');
        final authResult =
            await VaultAccessController.instance.authenticatePin('1234');
        expect(authResult, equals(VaultPinAuthentication.real));
        expect(VaultAccessController.instance.isUnlocked, isTrue);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              downloadsListProvider.overrideWith(_EmptyDownloadsNotifier.new),
            ],
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              onGenerateRoute: onGenerateAppRoute,
              home: const _TestParentScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Counter: 42'), findsOneWidget);
        expect(find.text('Status: initial'), findsOneWidget);

        // Push /vault while unlocked
        await tester.tap(find.text('Open Vault'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));

        // VaultScreen is rendered
        expect(find.byType(VaultScreen), findsOneWidget);

        // Tap back button
        await tester.tap(find.byType(BackButton));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));

        // Parent screen is restored with preserved state
        expect(find.text('Files Screen Test Double'), findsOneWidget);
        expect(find.text('Counter: 42'), findsOneWidget);
        expect(find.text('Status: returned_from_vault'), findsOneWidget);
        expect(find.byType(VaultScreen), findsNothing);
      },
    );
  });
}
