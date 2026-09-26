import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/security/fake_vault_screen.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/features/security/vault_screen.dart';
import 'package:video_downloader_app/features/security/vault_settings_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

void main() {
  setUp(() => VaultAccessController.instance.lock());

  testWidgets('Vault locked gate is localized and fits enlarged text', (
    tester,
  ) async {
    await _pumpScreen(tester, const VaultScreen());

    expect(find.text('Secure vault is locked'), findsOneWidget);
    expect(find.byKey(const ValueKey('vault-locked-gate')), findsOneWidget);
    expect(find.byKey(const ValueKey('vault-pin-indicators')), findsOneWidget);
    expect(find.byKey(const ValueKey('vault-pin-keypad')), findsOneWidget);
    expect(find.byKey(const ValueKey('vault-key-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('vault-key-biometric')), findsNothing);
    expect(find.byKey(const ValueKey('vault-key-delete')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Vault settings locked gate is localized and scroll-safe', (
    tester,
  ) async {
    await _pumpScreen(tester, const VaultSettingsScreen());

    expect(find.text('Vault settings are locked'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('vault-settings-locked-gate')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('vault-settings-pin-card')),
      findsOneWidget,
    );
    expect(find.text('Leave Vault settings'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('decoy Vault uses localized, theme-aware file cards', (
    tester,
  ) async {
    await _pumpScreen(tester, const FakeVaultScreen());

    expect(find.text('My videos'), findsOneWidget);
    expect(find.text('Flutter basics'), findsOneWidget);
    expect(find.byType(Card), findsNWidgets(3));
    expect(find.byKey(const ValueKey('fake-vault-file-0')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pumpScreen(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(320, 700);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      locale: const Locale('en'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: screen,
      ),
    ),
  );
  await tester.pump();
}
