import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/features/security/vault_screen.dart';
import 'package:video_downloader_app/services/vault_security_service.dart';
import 'package:video_downloader_app/services/vault_service.dart';

import '../../helpers/pump_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final access = VaultAccessController.instance;
  final security = VaultSecurityService.instance;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    security.resetForTesting();
    access.lock();
    access.handleLifecycleState(AppLifecycleState.resumed);
    VaultService.resetDeleteFileOverrideForTesting();
  });

  tearDown(() {
    VaultService.resetDeleteFileOverrideForTesting();
    security.resetForTesting();
    access.lock();
    access.handleLifecycleState(AppLifecycleState.resumed);
  });

  testWidgets('dialog rejects direct confirm re-entry while delete is pending',
      (tester) async {
    final completer = Completer<void>();
    var calls = 0;
    await tester.pumpApp(
      VaultDeleteConfirmationDialog(
        title: 'Delete',
        message: 'Confirm',
        confirmLabel: 'Delete',
        cancelLabel: 'Cancel',
        failureMessage: 'Still protected',
        retryLabel: 'Try again',
        onDelete: () {
          calls++;
          return completer.future;
        },
      ),
    );

    final state = tester.state<VaultDeleteConfirmationDialogState>(
      find.byType(VaultDeleteConfirmationDialog),
    );
    final first = state.confirmForTesting();
    await tester.pump();
    final second = state.confirmForTesting();

    expect(calls, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(VaultDeleteConfirmationDialog), findsOneWidget);

    completer.complete();
    await first;
    await second;
  });

  Future<void> authorize() async {
    await VaultService.initializePin('1234');
    expect(await access.authenticatePin('1234'), VaultPinAuthentication.real);
  }

  Directory makeTempDir() {
    final dir = Directory(
      '${Directory.systemTemp.path}vault-ui-delete-${DateTime.now().microsecondsSinceEpoch}',
    )..createSync();
    return dir;
  }

  Future<void> pumpVault(
    WidgetTester tester,
    File file, {
    required Future<List<File>> Function() load,
    required Future<void> Function(File) delete,
  }) async {
    await authorize();
    await tester.pumpApp(
      VaultScreen(
        loadVaultFilesOverride: load,
        deleteVaultFileOverride: delete,
      ),
      locale: const Locale('en'),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(file.uri.pathSegments.last.replaceFirst(RegExp(r'\.enc$'), '')),
      findsOneWidget,
    );
  }

  Future<void> openDeleteDialog(WidgetTester tester) async {
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete Permanently'));
    await tester.pumpAndSettle();
    expect(find.byType(VaultDeleteConfirmationDialog), findsOneWidget);
  }

  testWidgets('successful delete closes first, then refreshes the Vault index',
      (tester) async {
    final tempDir = makeTempDir();
    addTearDown(() => tempDir.delete(recursive: true));
    final file = File('${tempDir.path}/protected.mp4.enc')
      ..writeAsStringSync('encrypted');
    var loadCalls = 0;
    var deleteCalls = 0;
    final pending = Completer<void>();

    await pumpVault(
      tester,
      file,
      load: () async => loadCalls++ == 0 ? [file] : <File>[],
      delete: (target) async {
        deleteCalls++;
        await pending.future;
        await tester.runAsync(() => VaultService.deleteFromVault(target));
      },
    );
    await openDeleteDialog(tester);

    final state = tester.state<VaultDeleteConfirmationDialogState>(
      find.byType(VaultDeleteConfirmationDialog),
    );
    final first = state.confirmForTesting();
    await tester.pump();
    final second = state.confirmForTesting();
    expect(deleteCalls, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    pending.complete();
    await first;
    await second;
    await tester.pumpAndSettle();

    expect(find.byType(VaultDeleteConfirmationDialog), findsNothing);
    expect(find.text('protected.mp4'), findsNothing);
    expect(loadCalls, 2);
    expect(file.existsSync(), isFalse);
  });

  testWidgets('failed delete keeps a truthful retryable confirmation open',
      (tester) async {
    final tempDir = makeTempDir();
    addTearDown(() => tempDir.delete(recursive: true));
    final file = File('${tempDir.path}/protected.mp4.enc')
    ..writeAsStringSync('encrypted');
    var attempts = 0;
    var logicallyDeleted = false;

    await pumpVault(
      tester,
      file,
      load: () async => logicallyDeleted ? <File>[] : [file],
      delete: (target) async {
        attempts++;
        if (attempts == 1) throw StateError('injected failure');
        await VaultService.deleteFromVault(target);
        logicallyDeleted = true;
      },
    );
    await openDeleteDialog(tester);

    final state = tester.state<VaultDeleteConfirmationDialogState>(
      find.byType(VaultDeleteConfirmationDialog),
    );
    await state.confirmForTesting();
    await tester.pump();
    expect(attempts, 1);
    expect(find.text('The file could not be deleted and remains protected. Try again.'),
        findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.byType(VaultDeleteConfirmationDialog), findsOneWidget);
    expect(file.existsSync(), isTrue);

    await tester.runAsync(state.confirmForTesting);
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.byType(VaultDeleteConfirmationDialog), findsNothing);
    expect(file.existsSync(), isFalse);
  });

  testWidgets('index reload failure is shown after successful delete commit',
      (tester) async {
    final tempDir = makeTempDir();
    addTearDown(() => tempDir.delete(recursive: true));
    final file = File('${tempDir.path}/protected.mp4.enc')
      ..writeAsStringSync('encrypted');
    var loadCalls = 0;

    await pumpVault(
      tester,
      file,
      load: () async {
        loadCalls++;
        if (loadCalls == 1) return [file];
        throw StateError('reload failure');
      },
      delete: (target) async {
        await tester.runAsync(() => VaultService.deleteFromVault(target));
      },
    );
    await openDeleteDialog(tester);

    final state = tester.state<VaultDeleteConfirmationDialogState>(
      find.byType(VaultDeleteConfirmationDialog),
    );
    await state.confirmForTesting();
    await tester.pumpAndSettle();

    expect(find.byType(VaultDeleteConfirmationDialog), findsNothing);
    expect(find.byKey(const ValueKey('vault-index-error')), findsOneWidget);
    expect(file.existsSync(), isFalse);
    expect(find.text('The file could not be deleted and remains protected. Try again.'),
        findsNothing);
  });

  for (final commits in [false, true]) {
    testWidgets('revoked delayed deletion (commit=$commits) cannot republish protected data', (tester) async {
      final tempDir = makeTempDir();
      addTearDown(() => tempDir.delete(recursive: true));
      final file = File('${tempDir.path}/protected.mp4.enc')
        ..writeAsStringSync('encrypted');
      late Completer<void> started;
      late Completer<void> proceed;
      var loads = 0;
      VaultService.deleteFileOverride = (target) async {
        started.complete();
        await proceed.future;
        if (commits) {
          target.deleteSync();
        } else {
          throw const FileSystemException('injected failure');
        }
      };
      await pumpVault(tester, file,
        load: () async { loads++; return [file]; },
        delete: VaultService.deleteFromVault,
      );
      await openDeleteDialog(tester);
      final state = tester.state<VaultDeleteConfirmationDialogState>(find.byType(VaultDeleteConfirmationDialog));
      await tester.runAsync(() async {
        started = Completer<void>();
        proceed = Completer<void>();
        final deleting = state.confirmForTesting();
        await started.future;
        access.lock();
        proceed.complete();
        await deleting;
      });
      await tester.pumpAndSettle();
      expect(access.isUnlocked, isFalse);
      expect(find.byKey(const ValueKey('vault-locked-gate')), findsOneWidget);
      expect(find.text('protected.mp4'), findsNothing);
      expect(loads, 1);
      expect(file.existsSync(), !commits);
    });
  }
}
