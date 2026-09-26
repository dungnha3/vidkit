import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/settings/settings_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

void main() {
  Future<void> pumpCard(
    WidgetTester tester, {
    required bool isPro,
    required VoidCallback onOpenSubscription,
  }) async {
    tester.view.physicalSize = const Size(720, 1200);
    tester.view.devicePixelRatio = 2;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: SettingsSubscriptionCard(
              isPro: isPro,
              onOpenSubscription: onOpenSubscription,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('free card localizes, scales, and opens subscription', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var upgradeCalls = 0;

    await pumpCard(
      tester,
      isPro: false,
      onOpenSubscription: () => upgradeCalls++,
    );

    expect(find.text('Upgrade to Pro'), findsOneWidget);
    expect(
      find.text('Unlock 4K quality, batch downloads, and ad-free use'),
      findsOneWidget,
    );
    expect(find.text('Nâng cấp bản PRO'), findsNothing);
    expect(find.byIcon(Icons.arrow_forward_ios), findsOneWidget);
    final card = tester.widget<Container>(
      find.byKey(const Key('settings-subscription-card')),
    );
    final decoration = card.decoration! as BoxDecoration;
    final gradient = decoration.gradient! as LinearGradient;
    expect(gradient.colors, [VidKitColors.pro, VidKitColors.proDark]);
    expect(decoration.boxShadow, isNull);

    await tester.tap(find.text('Upgrade to Pro'));
    await tester.pump();

    expect(upgradeCalls, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pro card reports active access without upgrade action', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var upgradeCalls = 0;

    await pumpCard(
      tester,
      isPro: true,
      onOpenSubscription: () => upgradeCalls++,
    );

    expect(find.text('Pro member'), findsOneWidget);
    expect(find.text('Your Pro access is active.'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_forward_ios), findsOneWidget);

    await tester.tap(find.text('Pro member'));
    await tester.pump();

    expect(upgradeCalls, 1);
    expect(tester.takeException(), isNull);
  });
}
