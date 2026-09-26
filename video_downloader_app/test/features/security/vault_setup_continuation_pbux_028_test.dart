import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/downloads/files_screen.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';

import '../../helpers/pump_app.dart';

class _ProSubscriptionNotifier extends SubscriptionNotifier {
  @override
  SubscriptionState build() => const SubscriptionState(isPro: true);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    VaultAccessController.instance.clearPendingIntent();
    VaultAccessController.instance.lock();
  });

  testWidgets('successful first-time setup resumes the open Vault intent', (
    tester,
  ) async {
    var initialized = false;
    var authenticated = false;
    var opened = 0;
    final directory = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('vault-setup-'),
    ))!;
    addTearDown(() => directory.delete(recursive: true));

    await tester.pumpApp(
      FilesScreen(
        loadDirectories: () async => [directory],
        thumbnailPathFor: (_) async => null,
        hasVaultPin: () async => initialized,
        initializeVaultPin: (_) async => initialized = true,
        authenticateVaultPin: (_) async => authenticated = true,
        openVault: () async => opened++,
      ),
      overrides: [subscriptionProvider.overrideWith(_ProSubscriptionNotifier.new)],
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('library-shortcut-vault')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '1234');
    await tester.tap(find.text('Create PIN'));
    await tester.pumpAndSettle();

    expect(initialized, isTrue);
    expect(authenticated, isTrue);
    expect(opened, 1);
    expect(VaultAccessController.instance.pendingIntent, isNull);
  });

  testWidgets('successful first-time setup resumes the selected Move intent', (
    tester,
  ) async {
    var initialized = false;
    var moveCalls = 0;
    String? movedPath;
    final directory = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('vault-setup-'),
    ))!;
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}${Platform.pathSeparator}clip.mp4');
    await tester.runAsync(() => file.writeAsBytes([1]));

    await tester.pumpApp(
      FilesScreen(
        loadDirectories: () async => [directory],
        thumbnailPathFor: (_) async => null,
        hasVaultPin: () async => initialized,
        initializeVaultPin: (_) async => initialized = true,
        authenticateVaultPin: (_) async => true,
        hasVaultFile: (_) async => false,
        authenticateVaultMove: (_) async => true,
        moveToVault: (selected) async {
          moveCalls++;
          movedPath = selected.path;
        },
      ),
      overrides: [subscriptionProvider.overrideWith(_ProSubscriptionNotifier.new)],
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Options for clip.mp4'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move to secure vault'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '1234');
    await tester.tap(find.text('Create PIN'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move'));
    await tester.pumpAndSettle();

    expect(moveCalls, 1);
    expect(movedPath, file.path);
    expect(VaultAccessController.instance.pendingIntent, isNull);
  });

  testWidgets('cancelling first-time setup retains the original intent', (
    tester,
  ) async {
    final directory = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('vault-setup-'),
    ))!;
    addTearDown(() => directory.delete(recursive: true));

    await tester.pumpApp(
      FilesScreen(
        loadDirectories: () async => [directory],
        thumbnailPathFor: (_) async => null,
        hasVaultPin: () async => false,
        initializeVaultPin: (_) async {},
        authenticateVaultPin: (_) async => true,
      ),
      overrides: [subscriptionProvider.overrideWith(_ProSubscriptionNotifier.new)],
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('library-shortcut-vault')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(
      VaultAccessController.instance.pendingIntent?.operation,
      VaultContinuation.openVault,
    );
  });
}
