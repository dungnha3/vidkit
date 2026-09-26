import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/services/purchase_service.dart';

class _RecordingSubscriptionNotifier extends SubscriptionNotifier {
  CustomerInfo? lastCustomerInfo;

  @override
  SubscriptionState build() => const SubscriptionState();

  @override
  Future<void> updateFromCustomerInfo(CustomerInfo customerInfo) async {
    lastCustomerInfo = customerInfo;
    final entitlement = customerInfo.entitlements.active['pro_access'];
    state = SubscriptionState(
      isPro: entitlement?.isActive == true,
      proAccessType: entitlement?.isActive == true
          ? ProAccessType.other
          : ProAccessType.none,
    );
  }
}

class _FakePurchaseGateway implements PurchaseGateway {
  int configureCalls = 0;
  int listenerCalls = 0;
  int customerInfoCalls = 0;
  int offeringsCalls = 0;
  final configureErrors = <Object>[];
  final customerInfoErrors = <Object>[];
  CustomerInfo customerInfo = _customerInfo();
  Offerings offerings = const Offerings({});
  final configureCompleter = Completer<void>();
  final customerInfoCompleter = Completer<CustomerInfo>();
  void Function(CustomerInfo)? listener;

  @override
  Future<void> configure(String apiKey) async {
    configureCalls++;
    if (configureErrors.isNotEmpty) throw configureErrors.removeAt(0);
  }

  @override
  void addCustomerInfoUpdateListener(
    void Function(CustomerInfo customerInfo) listener,
  ) {
    listenerCalls++;
    this.listener = listener;
  }

  @override
  Future<CustomerInfo> getCustomerInfo() async {
    customerInfoCalls++;
    if (customerInfoErrors.isNotEmpty) throw customerInfoErrors.removeAt(0);
    return customerInfo;
  }

  @override
  Future<Offerings> getOfferings() async {
    offeringsCalls++;
    return offerings;
  }

  @override
  Future<CustomerInfo> purchasePackage(Package package) async => customerInfo;

  @override
  Future<CustomerInfo> restorePurchases() async => customerInfo;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await dotenv.load(fileName: '.env');
  });

  test('retries configuration after a failed initialization', () async {
    final gateway = _FakePurchaseGateway()
      ..configureErrors.add(StateError('temporary'));
    final container = ProviderContainer(
      overrides: [subscriptionProvider.overrideWith(_RecordingSubscriptionNotifier.new)],
    );
    addTearDown(container.dispose);
    final service = _service(container, gateway);

    await expectLater(service.getOfferings(), throwsA(isA<StateError>()));
    await service.getOfferings();

    expect(gateway.configureCalls, 2);
    expect(gateway.listenerCalls, 1);
    expect(gateway.customerInfoCalls, 1);
  });

  test('retries customer-info reconciliation without duplicate setup', () async {
    final gateway = _FakePurchaseGateway()
      ..customerInfoErrors.add(StateError('temporary'));
    final container = ProviderContainer(
      overrides: [subscriptionProvider.overrideWith(_RecordingSubscriptionNotifier.new)],
    );
    addTearDown(container.dispose);
    final service = _service(container, gateway);

    await expectLater(service.getOfferings(), throwsA(isA<StateError>()));
    await service.getOfferings();

    expect(gateway.configureCalls, 1);
    expect(gateway.listenerCalls, 1);
    expect(gateway.customerInfoCalls, 2);
  });

  test('shares one in-flight initialization between concurrent callers', () async {
    final gateway = _FakePurchaseGateway();
    final container = ProviderContainer(
      overrides: [subscriptionProvider.overrideWith(_RecordingSubscriptionNotifier.new)],
    );
    addTearDown(container.dispose);
    final service = _service(container, gateway);

    final first = service.initialize();
    final second = service.initialize();
    expect(identical(first, second), isTrue);
    await Future.wait([first, second]);

    expect(gateway.configureCalls, 1);
    expect(gateway.listenerCalls, 1);
    expect(gateway.customerInfoCalls, 1);
  });

  test('projects customer info only after successful reconciliation', () async {
    final gateway = _FakePurchaseGateway()
      ..customerInfoErrors.add(StateError('temporary'));
    final container = ProviderContainer(
      overrides: [subscriptionProvider.overrideWith(_RecordingSubscriptionNotifier.new)],
    );
    addTearDown(container.dispose);
    final service = _service(container, gateway);
    final notifier = container.read(subscriptionProvider.notifier)
        as _RecordingSubscriptionNotifier;

    await expectLater(service.initialize(), throwsA(isA<StateError>()));
    expect(notifier.lastCustomerInfo, isNull);
    await service.initialize();
    expect(notifier.lastCustomerInfo, isNotNull);
  });

  test('maps cancellation and service failures to typed purchase results', () async {
    final gateway = _FakePurchaseGateway();
    final container = ProviderContainer(
      overrides: [subscriptionProvider.overrideWith(_RecordingSubscriptionNotifier.new)],
    );
    addTearDown(container.dispose);
    final service = _service(container, gateway);
    final package = const Package(
      r'\$monthly',
      PackageType.monthly,
      StoreProduct(
        'pro_monthly',
        'Monthly Pro',
        'Monthly Pro',
        4.99,
        '\$4.99',
        'USD',
        productCategory: ProductCategory.subscription,
        subscriptionPeriod: 'P1M',
      ),
      PresentedOfferingContext('default', null, null),
    );

    await service.initialize();
    final cancelledGateway = _ThrowingPurchaseGateway(
      PlatformException(
        code: PurchasesErrorCode.purchaseCancelledError.index.toString(),
      ),
    );
    final cancelledService = _service(container, cancelledGateway);
    final cancelled = await cancelledService.purchasePackage(package);
    expect(cancelled.status, PurchaseAttemptStatus.cancelled);
  });

  test('uses authoritative active entitlement for purchase and restore outcomes', () async {
    final gateway = _FakePurchaseGateway()..customerInfo = _customerInfo(active: true);
    final container = ProviderContainer(
      overrides: [subscriptionProvider.overrideWith(_RecordingSubscriptionNotifier.new)],
    );
    addTearDown(container.dispose);
    final service = _service(container, gateway);
    final package = const Package(
      r'\$monthly',
      PackageType.monthly,
      StoreProduct(
        'pro_monthly',
        'Monthly Pro',
        'Monthly Pro',
        4.99,
        '\$4.99',
        'USD',
        productCategory: ProductCategory.subscription,
        subscriptionPeriod: 'P1M',
      ),
      PresentedOfferingContext('default', null, null),
    );

    final purchase = await service.purchasePackage(package);
    final restore = await service.restorePurchases();
    expect(purchase.status, PurchaseAttemptStatus.purchased);
    expect(restore.status, RestoreAttemptStatus.restored);
  });

  test('opens management only for an active recurring entitlement', () async {
    final gateway = _FakePurchaseGateway()
      ..customerInfo = _customerInfo(
        active: true,
        managementURL: 'https://store.example/manage',
      );
    final container = ProviderContainer(
      overrides: [subscriptionProvider.overrideWith(_RecordingSubscriptionNotifier.new)],
    );
    addTearDown(container.dispose);
    Uri? launched;
    final service = _service(
      container,
      gateway,
      launchExternal: (uri) async {
        launched = uri;
        return true;
      },
    );

    expect(await service.openSubscriptionManagement(), isTrue);
    expect(launched, Uri.parse('https://store.example/manage'));
  });
}

class _ThrowingPurchaseGateway extends _FakePurchaseGateway {
  _ThrowingPurchaseGateway(this.error);

  final Object error;

  @override
  Future<CustomerInfo> purchasePackage(Package package) async => throw error;
}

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

PurchaseService _service(
  ProviderContainer container,
  PurchaseGateway gateway, {
  Future<bool> Function(Uri uri)? launchExternal,
}) {
  final provider = Provider<PurchaseService>(
    (ref) => PurchaseService(
      ref,
      gateway: gateway,
      launchExternal: launchExternal,
    ),
  );
  return container.read(provider);
}
