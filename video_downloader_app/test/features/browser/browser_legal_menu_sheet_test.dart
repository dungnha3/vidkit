import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/browser_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/legal_compliance_service.dart';
import 'package:video_downloader_app/services/settings_service.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

void main() {
  testWidgets('legal menu follows locale, theme, scale, and action routing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 720);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final calls = <String>[];
    final scheme = ColorScheme.fromSeed(
      seedColor: Colors.deepPurple,
      surface: const Color(0xFFFFF4E8),
    );

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(colorScheme: scheme),
          home: Scaffold(
            body: BrowserLegalMenuSheet(
              onCopyrightNotice: () => calls.add('copyright'),
              onTermsOfService: () => calls.add('terms'),
              onPrivacyPolicy: () => calls.add('privacy'),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Copyright Notice'), findsOneWidget);
    expect(find.text('Terms of Use'), findsOneWidget);
    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(find.text('Help & Legal'), findsOneWidget);
    expect(find.text('Thông báo bản quyền'), findsNothing);

    final sheetMaterial = tester
        .widgetList<Material>(
          find.descendant(
            of: find.byType(BrowserLegalMenuSheet),
            matching: find.byType(Material),
          ),
        )
        .first;
    expect(sheetMaterial.color, scheme.surface);
    final sheetShape = sheetMaterial.shape! as RoundedRectangleBorder;
    expect(
      sheetShape.borderRadius.resolve(TextDirection.ltr).topLeft.x,
      UiRadius.large,
    );

    for (final label in const [
      'Copyright Notice',
      'Terms of Use',
      'Privacy Policy',
    ]) {
      final action = find.bySemanticsLabel(label);
      expect(action, findsOneWidget);
      await tester.ensureVisible(action);
      expect(tester.getRect(action).height, greaterThanOrEqualTo(48));
      await tester.tap(action);
    }

    expect(calls, const ['copyright', 'terms', 'privacy']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('legal dialogs follow the active theme and remain dismissible', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 720);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final scheme = ColorScheme.fromSeed(
      seedColor: Colors.teal,
      surface: const Color(0xFFE8F7F5),
    );
    late BuildContext pageContext;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData(colorScheme: scheme),
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Builder(
            builder: (context) {
              pageContext = context;
              return const Scaffold(body: SizedBox.expand());
            },
          ),
        ),
      ),
    );

    final service = LegalComplianceService.instance;
    final dialogs =
        <({String title, String close, Future<void> Function() open})>[
          (
            title: 'Copyright Notice',
            close: 'I Understand',
            open: () => service.showCopyrightDisclaimer(pageContext),
          ),
          (
            title: 'Terms of Use',
            close: 'Close',
            open: () => service.showTermsOfService(pageContext),
          ),
          (
            title: 'Privacy Policy',
            close: 'Close',
            open: () => service.showPrivacyPolicy(pageContext),
          ),
        ];

    for (final dialog in dialogs) {
      final future = dialog.open();
      await tester.pumpAndSettle();

      expect(find.text(dialog.title), findsOneWidget);
      final alert = tester.widget<AlertDialog>(find.byType(AlertDialog));
      expect(alert.backgroundColor, scheme.surface);
      final shape = alert.shape! as RoundedRectangleBorder;
      expect(
        shape.borderRadius.resolve(TextDirection.ltr).topLeft.x,
        UiRadius.large,
      );
      expect(find.widgetWithText(FilledButton, dialog.close), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text(dialog.close));
      await tester.pumpAndSettle();
      await future;
    }
  });

  testWidgets(
    'blocked-site and copyright-consent dialogs keep legal decisions intact',
    (tester) async {
      tester.view.physicalSize = const Size(640, 900);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final tempDirectory = await tester.runAsync(
        () => Directory.systemTemp.createTemp('vidkit-legal-test-'),
      );
      expect(tempDirectory, isNotNull);
      addTearDown(() async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              const MethodChannel('plugins.flutter.io/path_provider'),
              null,
            );
        if (await tempDirectory!.exists()) {
          await tempDirectory.delete(recursive: true);
        }
      });
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => tempDirectory!.path,
          );

      final scheme = ColorScheme.fromSeed(
        seedColor: Colors.indigo,
        surface: const Color(0xFFF7F8FC),
      );
      late BuildContext pageContext;
      await tester.pumpWidget(
        MaterialApp(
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
      );

      final service = LegalComplianceService.instance;
      final blockedFuture = service.showYouTubeBlockedDialog(pageContext);
      await tester.pumpAndSettle();
      final blockedAlert = tester.widget<AlertDialog>(find.byType(AlertDialog));
      expect(blockedAlert.backgroundColor, scheme.surface);
      expect(
        find.text('Use YouTube Premium for official offline viewing'),
        findsOneWidget,
      );
      expect(find.widgetWithText(FilledButton, 'I Understand'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'I Understand'));
      await tester.pumpAndSettle();
      await blockedFuture;

      final declinedFuture = service.checkAndShowCopyrightConsent(pageContext);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pumpAndSettle();
      expect(find.widgetWithText(OutlinedButton, 'Decline'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Agree'), findsOneWidget);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Decline'));
      await tester.pumpAndSettle();
      expect(await declinedFuture, isFalse);
      expect(
        await tester.runAsync(SettingsService.isCopyrightAccepted),
        isFalse,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
