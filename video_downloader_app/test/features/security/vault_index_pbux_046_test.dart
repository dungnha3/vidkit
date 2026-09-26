import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/features/security/vault_screen.dart';
import 'package:video_downloader_app/services/vault_security_service.dart';
import 'package:video_downloader_app/services/vault_service.dart';

import '../../helpers/pump_app.dart';

class _MemoryCredentialStorage implements VaultCredentialStorage {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final security = VaultSecurityService.instance;
  final access = VaultAccessController.instance;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    security.resetForTesting();
    access.lock();
    access.clearPendingIntent();
    final credentials = _MemoryCredentialStorage();
    VaultService.credentialStorageOverride = credentials;
    await VaultService.initializePin('1234');
    expect(await access.authenticatePin('1234'), VaultPinAuthentication.real);
  });

  tearDown(() {
    security.resetForTesting();
    access.lock();
    VaultService.resetCredentialStorageForTesting();
  });

  testWidgets(
    'pending index shows loading and a successful empty result is distinct',
    (tester) async {
      final files = Completer<List<File>>();
      await tester.pumpApp(
        VaultScreen(loadVaultFilesOverride: () => files.future),
      );
      await tester.pump();

      expect(find.byKey(const ValueKey('vault-index-loading')), findsOneWidget);
      expect(find.text('Vault is empty'), findsNothing);
      expect(find.byKey(const ValueKey('vault-index-error')), findsNothing);

      files.complete(<File>[]);
      await tester.pump();
      expect(find.text('Vault is empty'), findsOneWidget);
      expect(find.byKey(const ValueKey('vault-index-loading')), findsNothing);
    },
  );

  testWidgets(
    'index failures show retryable error and retry publishes the new result',
    (tester) async {
      final first = Completer<List<File>>();
      final second = Completer<List<File>>();
      var calls = 0;
      await tester.pumpApp(
        VaultScreen(
          loadVaultFilesOverride: () {
            calls++;
            return calls == 1 ? first.future : second.future;
          },
        ),
      );
      await tester.pump();
      first.completeError(const FileSystemException('index unavailable'));
      await tester.pump();

      expect(find.byKey(const ValueKey('vault-index-error')), findsOneWidget);
      expect(
        find.text(
          'Vault files could not be loaded. Your protected files are still safe.',
        ),
        findsOneWidget,
      );
      expect(find.text('Vault is empty'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('vault-index-retry')));
      await tester.pump();
      expect(calls, 2);
      expect(find.byKey(const ValueKey('vault-index-loading')), findsOneWidget);

      second.complete(<File>[]);
      await tester.pump();
      expect(find.text('Vault is empty'), findsOneWidget);
      expect(find.byKey(const ValueKey('vault-index-error')), findsNothing);
    },
  );

  testWidgets(
    'per-file stat failure is an index error, never a false empty state',
    (tester) async {
      final missing = File(
        '${Directory.current.path}/missing-vault-index-file.enc',
      );
      await tester.pumpApp(
        VaultScreen(loadVaultFilesOverride: () async => [missing]),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byKey(const ValueKey('vault-index-error')), findsOneWidget);
      expect(find.text('Vault is empty'), findsNothing);
    },
  );

  testWidgets(
    'revocation invalidates a pending load and ignores its late completion',
    (tester) async {
      final first = Completer<List<File>>();
      final second = Completer<List<File>>();
      var calls = 0;
      final published = File('${Directory.current.path}/pubspec.yaml');
      await tester.pumpApp(
        VaultScreen(
          loadVaultFilesOverride: () {
            calls++;
            return calls == 1 ? first.future : second.future;
          },
        ),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('vault-index-loading')), findsOneWidget);

      access.lock();
      await tester.pump();
      expect(find.byKey(const ValueKey('vault-locked-gate')), findsOneWidget);
      expect(find.text('pubspec.yaml'), findsNothing);

      expect(await access.authenticatePin('1234'), VaultPinAuthentication.real);
      await tester.pump();
      expect(calls, 2);
      second.complete(<File>[]);
      await tester.pump();
      expect(find.text('Vault is empty'), findsOneWidget);

      first.complete([published]);
      await tester.pump();
      expect(find.text('Vault is empty'), findsOneWidget);
      expect(find.text('pubspec.yaml'), findsNothing);
    },
  );
}
