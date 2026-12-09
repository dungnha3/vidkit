import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:video_downloader_app/features/settings/providers/settings_providers.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/features/settings/subscription_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/purchase_service.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

class _SubscriptionNotifier extends SubscriptionNotifier {
  @override
  SubscriptionState build() => const SubscriptionState();
}

class _ActiveSubscriptionNotifier extends SubscriptionNotifier {
  @override
  SubscriptionState build() => const SubscriptionState(
    isPro: true,
    proAccessType: ProAccessType.recurring,
  );
}

class _FakePurchaseGateway implements PurchaseGateway {
  _FakePurchaseGateway(this.packages);

  final List<Package> packages;
  bool activeCustomer = false;
  String? managementURL;
  Completer<CustomerInfo>? nextCustomerInfo;
  var customerInfoCalls = 0;
  final purchaseCalls = <Package>[];
  final purchaseResults = <Future<PurchaseAttemptResult>>[];
  var restoreCalls = 0;
  final restoreResults = <Future<RestoreAttemptResult>>[];

  @override
  Future<void> configure(String apiKey) async {}

  @override
  void addCustomerInfoUpdateListener(
    void Function(CustomerInfo customerInfo) listener,
  ) {}

  @override
  Future<CustomerInfo> getCustomerInfo() async {
    customerInfoCalls++;
    final pending = nextCustomerInfo;
    if (pending != null) return pending.future;
    return _customerInfo(active: activeCustomer, managementURL: managementURL);
  }

  @override
  Future<Offerings> getOfferings() async {
    final offering = Offering('default', 'Default', const {}, packages);
    return Offerings({'default': offering}, current: offering);
  }

  @override
  Future<CustomerInfo> purchasePackage(Package package) {
    purchaseCalls.add(package);
    final result = purchaseResults.removeAt(0);
    return result.then((value) {
      if (value.status == PurchaseAttemptStatus.purchased) {
        return _customerInfo(active: true);
      }
      if (value.status == PurchaseAttemptStatus.cancelled) {
        throw PlatformException(
          code: PurchasesErrorCode.purchaseCancelledError.index.toString(),
        );
      }
      throw StateError(value.status.name);
    });
  }

  @override
  Future<CustomerInfo> restorePurchases() {
    restoreCalls++;
    final result = restoreResults.removeAt(0);
    return result.then((value) {
      if (value.status == RestoreAttemptStatus.restored) {
        return _customerInfo(active: true);
      }
      if (value.status == RestoreAttemptStatus.noPurchases) {
        return _customerInfo();
      }
      throw StateError(value.status.name);
    });
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('failed purchase keeps selection and rejects re-entry', (tester) async {
    final package = _package();
    final first = Completer<PurchaseAttemptResult>();
    final gateway = _FakePurchaseGateway([package])
      ..purchaseResults.add(first.future)
      ..purchaseResults.add(
        Future.value(const PurchaseAttemptResult(PurchaseAttemptStatus.purchased)),
      );
    await _pump(tester, gateway);

    await _scrollToPackageAndAction(tester);
    await tester.tap(find.text('1 month'));
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pump();
    await tester.tapAt(tester.getCenter(find.byType(FilledButton).first));
    expect(gateway.purchaseCalls, hasLength(1));

    first.complete(const PurchaseAttemptResult(PurchaseAttemptStatus.failed));
    await tester.pump();
    expect(find.text('The purchase was not completed.'), findsOneWidget);
    expect(find.text('1 month'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(gateway.purchaseCalls, hasLength(2));
  });

  testWidgets('cancelled purchase remains on screen without error styling', (tester) async {
    final package = _package();
    final gateway = _FakePurchaseGateway([package])
      ..purchaseResults.add(
        Future.value(const PurchaseAttemptResult(PurchaseAttemptStatus.cancelled)),
      );
    await _pump(tester, gateway);

    await _scrollToPackageAndAction(tester);
    await tester.tap(find.text('1 month'));
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Purchase cancelled. You can try again any time.'), findsOneWidget);
    expect(find.byType(SubscriptionScreen), findsOneWidget);
  });

  testWidgets('restore failure remains retryable on the subscription screen', (tester) async {
    final package = _package();
    final gateway = _FakePurchaseGateway([package])
      ..restoreResults.add(
        Future.value(const RestoreAttemptResult(RestoreAttemptStatus.failed)),
      )
      ..restoreResults.add(
        Future.value(const RestoreAttemptResult(RestoreAttemptStatus.noPurchases)),
      );
    await _pump(tester, gateway);

    await tester.scrollUntilVisible(
      find.text('Restore purchases'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Restore purchases'));
    await tester.pumpAndSettle();
    expect(find.text('Your purchases could not be restored.'), findsOneWidget);
    expect(find.byType(SubscriptionScreen), findsOneWidget);

    await tester.tap(find.text('Restore purchases'));
    await tester.pumpAndSettle();
    expect(find.text('No active purchases were found.'), findsOneWidget);
    expect(gateway.restoreCalls, 2);
  });

  testWidgets('active recurring subscribers can reach management', (tester) async {
    final gateway = _FakePurchaseGateway([_package()])
      ..activeCustomer = true
      ..managementURL = 'https://store.example/manage';
    await _pump(
      tester,
      gateway,
      active: true,
      launchExternal: (_) async => true,
    );

    await tester.scrollUntilVisible(
      find.text('Manage subscription'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Your recurring subscription is active.'), findsOneWidget);
    await tester.tap(find.text('Manage subscription'));
    await tester.pumpAndSettle();
    expect(find.byType(SubscriptionScreen), findsOneWidget);
  });

  testWidgets(
    'PBUX-009: SubscriptionScreen waits for entitlement hydration before rendering Free or active Pro UI',
    (tester) async {
      final customerInfoCompleter = Completer<CustomerInfo>();
      final gateway = _FakePurchaseGateway([_package()])
        ..nextCustomerInfo = customerInfoCompleter;

      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            purchaseServiceProvider.overrideWith(
              (ref) => PurchaseService(ref, gateway: gateway),
            ),
            subscriptionProvider.overrideWith(_SubscriptionNotifier.new),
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
            home: const SubscriptionScreen(),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Continue'), findsNothing);
      expect(find.byIcon(Icons.ondemand_video), findsNothing);

      customerInfoCompleter.complete(_customerInfo(active: true));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Your recurring subscription is active.'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text('Your recurring subscription is active.'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.ondemand_video), findsNothing);
    },
  );
}

Future<void> _scrollToPackageAndAction(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.text('1 month'),
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(find.text('Continue'));
}

Future<void> _pump(
  WidgetTester tester,
  _FakePurchaseGateway gateway, {
  bool active = false,
  Future<bool> Function(Uri uri)? launchExternal,
}) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        purchaseServiceProvider.overrideWith(
          (ref) => PurchaseService(
            ref,
            gateway: gateway,
            launchExternal: launchExternal,
          ),
        ),
        subscriptionProvider.overrideWith(
          active ? _ActiveSubscriptionNotifier.new : _SubscriptionNotifier.new,
        ),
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
        home: const SubscriptionScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Package _package() => const Package(
  r'\$monthly',
  PackageType.monthly,
  StoreProduct(
    'pro_monthly',
    'Monthly Pro access',
    'VidKit Pro Monthly',
    4.99,
    '\$4.99',
    'USD',
    productCategory: ProductCategory.subscription,
    subscriptionPeriod: 'P1M',
  ),
  PresentedOfferingContext('default', null, null),
);

CustomerInfo _customerInfo({bool active = false, String? managementURL}) {
  final entitlement = EntitlementInfo(
    'pro_access',
    active,
    true,
    '2026-01-01T00:00:00Z',
    '2026-01-01T00:00:00Z',
    'pro_monthly',
    false,
    periodType: PeriodType.normal,
    expirationDate: active ? '2099-01-01T00:00:00Z' : null,
  );
  return CustomerInfo(
  EntitlementInfos(
    {'pro_access': entitlement},
    active ? {'pro_access': entitlement} : const {},
  ),
  const {},
  active ? const ['pro_monthly'] : const [],
  const [],
  const [],
  '2026-01-01T00:00:00Z',
  'test-user',
  const {},
  '2026-01-01T00:00:00Z',
  managementURL: managementURL,
  );
}
