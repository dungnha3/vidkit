import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:video_downloader_app/features/settings/providers/settings_providers.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/features/settings/subscription_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/purchase_service.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

class _FixedSubscriptionNotifier extends SubscriptionNotifier {
  @override
  SubscriptionState build() => const SubscriptionState(isEntitlementLoaded: true);
}

class _PackagePurchaseService extends Mock implements PurchaseService {
  @override
  Future<List<Package>> getOfferings() async => [
    const Package(
      r'$monthly',
      PackageType.monthly,
      StoreProduct(
        'pro_monthly',
        'Monthly Pro access',
        'VidKit Pro Monthly',
        1234567.89,
        r'$1,234,567.89',
        'USD',
        productCategory: ProductCategory.subscription,
        subscriptionPeriod: 'P1M',
      ),
      PresentedOfferingContext('default', null, null),
    ),
  ];
}

void main() {
  testWidgets('Subscription screen follows the active theme at enlarged text', (
    tester,
  ) async {
    await _pumpSubscription(tester);

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, isNot(const Color(0xFF1E1E24)));
    expect(find.byTooltip('Close'), findsOneWidget);
    expect(find.byKey(const ValueKey('subscription-hero')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('subscription-benefits-card')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.byKey(const ValueKey('subscription-benefits-card')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('package selection keeps price and primary action usable', (
    tester,
  ) async {
    await _pumpSubscription(tester);

    await tester.scrollUntilVisible(
      find.text('1 month'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('1 month'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 month'));
    await tester.pump();

    expect(
      find.byKey(const ValueKey(r'subscription-package-$monthly')),
      findsOneWidget,
    );

    final purchaseButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Continue'),
    );
    expect(purchaseButton.onPressed, isNotNull);
    expect(find.text(r'$1,234,567.89'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pumpSubscription(WidgetTester tester) async {
  tester.view.physicalSize = const Size(320, 700);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        purchaseServiceProvider.overrideWithValue(_PackagePurchaseService()),
        subscriptionProvider.overrideWith(_FixedSubscriptionNotifier.new),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: SubscriptionScreen(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
