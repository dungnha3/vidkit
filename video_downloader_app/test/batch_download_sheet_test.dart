import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:video_downloader_app/features/settings/providers/settings_providers.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/features/settings/subscription_screen.dart';
import 'package:video_downloader_app/services/batch_grabber.dart';
import 'package:video_downloader_app/features/browser/batch_download_coordinator.dart';
import 'package:video_downloader_app/services/purchase_service.dart';
import 'package:video_downloader_app/widgets/batch_download_sheet.dart';

import 'helpers/pump_app.dart';

class _FixedSubscriptionNotifier extends SubscriptionNotifier {
  _FixedSubscriptionNotifier(this.initialState);

  final SubscriptionState initialState;

  @override
  SubscriptionState build() => initialState;
}

class _EmptyPurchaseService extends Mock implements PurchaseService {
  @override
  Future<List<Package>> getOfferings() async => const [];
}

void main() {
  const items = [
    MediaItem(url: 'https://example.com/a.mp4', type: MediaType.video),
    MediaItem(url: 'https://example.com/b.mp3', type: MediaType.audio),
    MediaItem(url: 'https://example.com/c.jpg', type: MediaType.image),
  ];

  Future<void> pumpSheet(
    WidgetTester tester, {
    List<MediaItem> sheetItems = items,
    Future<dynamic> Function(List<MediaItem>)? onDownload,
    SubscriptionState subscription = const SubscriptionState(isEntitlementLoaded: true),
  }) async {
    await tester.pumpApp(
      Scaffold(
        body: BatchDownloadSheet(
          items: sheetItems,
          onDownload: onDownload ?? (_) async {},
        ),
      ),
      overrides: [
        subscriptionProvider.overrideWith(
          () => _FixedSubscriptionNotifier(subscription),
        ),
      ],
    );
  }

  Future<void> openSheet(
    WidgetTester tester, {
    required SubscriptionState subscription,
    required Future<dynamic> Function(List<MediaItem>) onDownload,
    bool stubPurchases = false,
  }) async {
    await tester.pumpApp(
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              builder: (_) =>
                  BatchDownloadSheet(items: items, onDownload: onDownload),
            ),
            child: const Text('open'),
          ),
        ),
      ),
      overrides: [
        subscriptionProvider.overrideWith(
          () => _FixedSubscriptionNotifier(subscription),
        ),
        if (stubPurchases)
          purchaseServiceProvider.overrideWithValue(_EmptyPurchaseService()),
      ],
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  group('BatchDownloadSheet', () {
    testWidgets('preparation failure stays sheet-owned and retries selection once', (tester) async {
      var attempts = 0;
      await openSheet(tester,
        subscription: const SubscriptionState(isPro: true, isEntitlementLoaded: true),
        onDownload: (selected) async {
          attempts++;
          if (attempts == 1) throw StateError('consent persistence failed');
          return BatchQueueResult(accepted: selected, failures: const []);
        },
      );
      await tester.tap(find.text('a.mp4'));
      await tester.pump();
      await tester.tap(find.text('Download (1)'));
      await tester.pumpAndSettle();
      expect(find.text('The operation could not be completed. Please try again.'), findsOneWidget);
      expect(attempts, 1);
      await tester.tap(find.text('Download (1)'));
      await tester.pumpAndSettle();
      expect(attempts, 2);
      expect(find.text('Queued 1 item(s).'), findsOneWidget);
      expect(find.text('The operation could not be completed. Please try again.'), findsNothing);
    });
    testWidgets('shows item count and file names', (tester) async {
      await pumpSheet(tester);
      expect(find.text('Found 3 media'), findsOneWidget);
      expect(find.text('a.mp4'), findsOneWidget);
      expect(find.text('b.mp3'), findsOneWidget);
      expect(find.text('c.jpg'), findsOneWidget);
    });

    testWidgets('download button disabled until selection', (tester) async {
      await pumpSheet(tester);
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
    });

    testWidgets('select all checks every checkbox and enables download', (
      tester,
    ) async {
      await pumpSheet(tester);
      await tester.tap(find.text('Select all'));
      await tester.pump();

      final checkboxes = tester.widgetList<Checkbox>(find.byType(Checkbox));
      expect(checkboxes.every((checkbox) => checkbox.value == true), isTrue);
      expect(find.text('Download (3)'), findsOneWidget);
    });

    testWidgets('Pro download returns only the selected item', (tester) async {
      List<MediaItem>? downloaded;
      await openSheet(
        tester,
        subscription: const SubscriptionState(isPro: true, isEntitlementLoaded: true),
        onDownload: (selected) async {
          downloaded = selected;
        },
      );

      await tester.tap(find.text('a.mp4'));
      await tester.pump();
      await tester.tap(find.text('Download (1)'));
      await tester.pumpAndSettle();

      expect(downloaded, isNotNull);
      expect(downloaded!.single.url, 'https://example.com/a.mp4');
    });

    testWidgets('Free users are sent to the paywall without downloading', (
      tester,
    ) async {
      List<MediaItem>? downloaded;
      await openSheet(
        tester,
        subscription: const SubscriptionState(isEntitlementLoaded: true),
        onDownload: (selected) async {
          downloaded = selected;
        },
        stubPurchases: true,
      );

      await tester.tap(find.text('a.mp4'));
      await tester.pump();
      await tester.tap(find.text('Download (1)'));
      await tester.pumpAndSettle();

      expect(downloaded, isNull);
      expect(find.byType(SubscriptionScreen), findsOneWidget);
    });

    testWidgets('empty list shows empty state', (tester) async {
      await pumpSheet(tester, sheetItems: const []);
      expect(find.text('No media found on this page'), findsOneWidget);
    });

    testWidgets('localizes and fits a compact viewport at 200% text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(640, 1000);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpApp(
        const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: BatchDownloadSheet(items: items, onDownload: _ignoreItems),
          ),
        ),
        locale: const Locale('es'),
        overrides: [
          subscriptionProvider.overrideWith(
            () => _FixedSubscriptionNotifier(const SubscriptionState(isEntitlementLoaded: true)),
          ),
        ],
      );

      expect(find.text('3 elementos multimedia encontrados'), findsOneWidget);
      expect(find.text('Seleccionar todo'), findsOneWidget);
      expect(find.text('Descargar (0)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'partial queue reports failures and retries only failed items',
      (tester) async {
        final submitted = <List<MediaItem>>[];
        var attempt = 0;
        await openSheet(
          tester,
          subscription: const SubscriptionState(isPro: true, isEntitlementLoaded: true),
          onDownload: (selected) async {
            submitted.add(selected);
            attempt++;
            if (attempt == 1) {
              return BatchQueueResult(
                accepted: [selected.first],
                failures: [...selected.skip(1).map(BatchQueueFailure.new)],
              );
            }
            return BatchQueueResult(accepted: selected, failures: const []);
          },
        );

        await tester.tap(find.text('Select all'));
        await tester.pump();
        await tester.tap(find.text('Download (3)'));
        await tester.pumpAndSettle();

        expect(find.text('Queued 1; 2 failed.'), findsOneWidget);
        expect(find.text('Retry failed'), findsOneWidget);
        await tester.tap(find.text('Retry failed'));
        await tester.pumpAndSettle();

        expect(submitted, hasLength(2));
        expect(submitted[0], hasLength(3));
        expect(submitted[1].map((item) => item.url), [
          items[1].url,
          items[2].url,
        ]);
        expect(find.text('Queued 3 item(s).'), findsOneWidget);
      },
    );
  });
}

Future<void> _ignoreItems(List<MediaItem> _) async {}

