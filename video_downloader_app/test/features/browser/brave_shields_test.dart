import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/browser_screen.dart';
import 'package:video_downloader_app/features/browser/providers/adblock_provider.dart';
import 'package:video_downloader_app/features/browser/widgets/shields_panel_sheet.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/adblock_manager.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

void main() {
  tearDown(() {
    AdBlockManager().resetForTesting();
  });

  group('AdBlockManager tracking parameter stripping', () {
    test('strips known tracking params while preserving functional params and fragment', () {
      const input =
          'https://shop.example.com/watch?v=abc123&utm_source=newsletter&fbclid=xyz&page=2#comments';
      final result = AdBlockManager.stripTrackingParamsWithCount(input);

      expect(result.strippedCount, 2);
      expect(
        result.url,
        'https://shop.example.com/watch?v=abc123&page=2#comments',
      );
      expect(AdBlockManager.stripTrackingParams(input), result.url);
    });

    test('drops query delimiter cleanly when all params are trackers', () {
      final result = AdBlockManager.stripTrackingParamsWithCount(
        'https://example.com/article?gclid=123&UTM_MEDIUM=social',
      );

      expect(result.strippedCount, 2);
      expect(result.url, 'https://example.com/article');
    });

    test('leaves clean or non-http URLs untouched', () {
      const clean = 'https://example.com/video?id=99';
      const mailto = 'mailto:hi@example.com?utm_source=test';

      expect(AdBlockManager.stripTrackingParamsWithCount(clean).strippedCount, 0);
      expect(AdBlockManager.stripTrackingParamsWithCount(clean).url, clean);
      expect(AdBlockManager.stripTrackingParamsWithCount(mailto).url, mailto);
    });
  });

  group('AdBlockManager ShieldLevel standard vs aggressive', () {
    test('blocks third-party analytics only in aggressive mode and preserves first-party', () {
      final manager = AdBlockManager()..resetForTesting();

      expect(
        manager.shouldBlockRequest(
          'https://www.google-analytics.com/collect?v=1',
          pageHost: 'news.example.com',
          level: ShieldLevel.standard,
        ),
        isFalse,
      );
      expect(
        manager.shouldBlockRequest(
          'https://analytics.google.com/g/collect?v=2',
          pageHost: 'news.example.com',
          level: ShieldLevel.aggressive,
        ),
        isTrue,
      );
      expect(
        manager.shouldBlockRequest(
          'https://connect.facebook.net/en_US/fbevents.js',
          pageHost: 'news.example.com',
          level: ShieldLevel.aggressive,
        ),
        isTrue,
      );
      expect(
        manager.shouldBlockRequest(
          'https://analytics.google.com/g/collect?v=2',
          pageHost: 'docs.google.com',
          level: ShieldLevel.aggressive,
        ),
        isFalse,
      );
    });

    test('explicit exception rules still override aggressive third-party blocking', () {
      final manager = AdBlockManager()
        ..loadRulesForTesting('@@||analytics.google.com^');

      expect(
        manager.shouldBlockRequest(
          'https://analytics.google.com/g/collect?v=2',
          pageHost: 'news.example.com',
          level: ShieldLevel.aggressive,
        ),
        isFalse,
      );
    });
  });

  group('AdBlockManager privacy script builder', () {
    test('configures GPC, fingerprint guard, and aggressive scroll recovery flags', () {
      final guarded = AdBlockManager.buildPrivacyProtectionScript(
        fingerprintProtection: true,
        aggressive: true,
      );
      final minimal = AdBlockManager.buildPrivacyProtectionScript(
        fingerprintProtection: false,
        aggressive: false,
      );

      expect(guarded, contains('globalPrivacyControl'));
      expect(guarded, contains('__vidkitFingerprintProtection = true'));
      expect(guarded, contains('hardwareConcurrency'));
      expect(guarded, contains('if (true)'));

      expect(minimal, contains('globalPrivacyControl'));
      expect(minimal, contains('__vidkitFingerprintProtection = false'));
      expect(minimal, contains('if (false)'));
    });
  });

  group('BraveShieldsSheet widget', () {
    testWidgets('updates per-site master toggle, protection level, and granular shield controls', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(420, 860);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      late ProviderContainer container;
      await tester.pumpWidget(
        ProviderScope(
          child: Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              return MaterialApp(
                theme: AppTheme.dark,
                locale: const Locale('en'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: const Scaffold(
                  body: BraveShieldsSheet(
                    host: 'www.example.com',
                    pageBlockedCount: 14,
                  ),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('VidKit Shields'), findsOneWidget);
      expect(find.text('example.com'), findsOneWidget);
      expect(find.text('14'), findsOneWidget);
      expect(find.text('Shields are UP'), findsOneWidget);

      // Switch to Aggressive mode
      await tester.tap(find.byKey(const ValueKey('shields-level-aggressive')));
      await tester.pumpAndSettle();
      expect(container.read(shieldLevelProvider), ShieldLevel.aggressive);

      // Disable Popups for example.com
      await tester.ensureVisible(find.byKey(const ValueKey('shields-toggle-popups')));
      await tester.tap(find.byKey(const ValueKey('shields-toggle-popups')));
      await tester.pumpAndSettle();
      expect(
        container.read(popupBlockDisabledDomainsProvider),
        contains('example.com'),
      );

      // Toggle tracking parameter stripping OFF
      await tester.ensureVisible(find.byKey(const ValueKey('shields-toggle-tracking')));
      await tester.tap(find.byKey(const ValueKey('shields-toggle-tracking')));
      await tester.pumpAndSettle();
      expect(container.read(trackingParamStripProvider), isFalse);

      // Toggle fingerprint protection OFF
      await tester.ensureVisible(find.byKey(const ValueKey('shields-toggle-fingerprint')));
      await tester.tap(find.byKey(const ValueKey('shields-toggle-fingerprint')));
      await tester.pumpAndSettle();
      expect(container.read(fingerprintProtectionProvider), isFalse);

      // Disable shields specifically for example.com
      await tester.ensureVisible(find.byKey(const ValueKey('shields-master-toggle')));
      await tester.tap(find.byKey(const ValueKey('shields-master-toggle')));
      await tester.pumpAndSettle();
      expect(
        container.read(adBlockDisabledDomainsProvider),
        contains('example.com'),
      );
      expect(find.text('Shields are DOWN'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders cleanly at 320dp with 200% text scaling', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          child: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: MaterialApp(
              theme: AppTheme.light,
              locale: const Locale('vi'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(
                body: BraveShieldsSheet(
                  host: 'video.example.org',
                  pageBlockedCount: 9,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('shields-master-toggle')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('BrowserAddressBarView shield affordance', () {
    testWidgets('shows active vs inactive shield state and invokes onShieldTap', (
      tester,
    ) async {
      var shieldTaps = 0;
      final controller = TextEditingController();
      addTearDown(controller.dispose);

      Widget buildBar({required bool active}) {
        return MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: BrowserAddressBarView(
              isStartPage: false,
              isEditingUrl: false,
              isAdBlockActiveForPage: active,
              blockedCount: 7,
              tabCount: 1,
              displayTitle: 'example.com',
              isLoading: false,
              urlController: controller,
              onBack: () {},
              onHome: () {},
              onAddressTap: () {},
              onUrlChanged: (_) {},
              onSubmitted: (_) {},
              onEditingComplete: () {},
              onShowTabs: () {},
              onShowMenu: () {},
              onShieldTap: () => shieldTaps++,
            ),
          ),
        );
      }

      await tester.pumpWidget(buildBar(active: true));
      await tester.pump();
      expect(find.byIcon(Icons.shield), findsOneWidget);
      expect(find.text('7'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('browser-shield-button')));
      await tester.pump();
      expect(shieldTaps, 1);

      await tester.pumpWidget(buildBar(active: false));
      await tester.pump();
      expect(find.byIcon(Icons.shield_outlined), findsOneWidget);
      expect(find.text('7'), findsNothing);
    });
  });
}
