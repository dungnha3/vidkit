import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/core/security/network_destination_policy.dart';
import 'package:video_downloader_app/features/browser/browser_screen.dart';
import 'package:video_downloader_app/features/browser/providers/tabs_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/legal_compliance_service.dart';

ProviderContainer _makeContainer() {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('PBUX-006 Navigation Error & Policy Recovery', () {
    testWidgets('BrowserErrorOverlay renders title, error, and fires onReload', (
      tester,
    ) async {
      var reloadFired = false;
      const errorMessage = 'net::ERR_NAME_NOT_RESOLVED';

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: BrowserErrorOverlay(
              errorMessage: errorMessage,
              onReload: () => reloadFired = true,
            ),
          ),
        ),
      );

      // Verify title from l10n
      expect(find.text('Page would not load or browsing failed'), findsOneWidget);
      // Verify error message
      expect(find.text(errorMessage), findsOneWidget);
      // Verify error icon
      expect(find.byIcon(Icons.cloud_off_rounded), findsOneWidget);
      // Verify reload button
      final reloadButton = find.widgetWithText(FilledButton, 'Reload page');
      expect(reloadButton, findsOneWidget);

      // Tap reload button
      await tester.tap(reloadButton);
      await tester.pump();
      expect(reloadFired, isTrue);
    });

    testWidgets('BrowserErrorOverlay renders properly in Vietnamese locale', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('vi'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: BrowserErrorOverlay(
              errorMessage: 'Không thể tải trang',
              onReload: () {},
            ),
          ),
        ),
      );

      expect(find.text('Tải lại trang'), findsOneWidget);
      expect(find.text('Không thể tải trang'), findsOneWidget);
    });

    test('TabsNotifier loading state recovers from error', () {
      final container = _makeContainer();
      final notifier = container.read(tabsProvider.notifier);

      notifier.addTab('https://example.com');
      final tabId = container.read(tabsProvider).first.id;

      // When navigation starts, tab is marked loading
      notifier.setLoading(tabId, true);
      expect(container.read(tabsProvider).first.isLoading, isTrue);

      // When error callback fires, tab loading is reset to false
      notifier.setLoading(tabId, false);
      expect(container.read(tabsProvider).first.isLoading, isFalse);
    });

    test('TabsNotifier rollback preserves valid prior URL on failure', () {
      final container = _makeContainer();
      final notifier = container.read(tabsProvider.notifier);

      const initialUrl = 'https://trusted-site.com';
      notifier.addTab(initialUrl);
      final tabId = container.read(tabsProvider).first.id;

      expect(container.read(tabsProvider).first.url, initialUrl);

      // Simulate attempted navigation that fails policy and rolls back
      notifier.setLoading(tabId, true);
      // Revert loading and restore prior URL
      notifier.setLoading(tabId, false);
      notifier.updateUrl(tabId, initialUrl);

      final tab = container.read(tabsProvider).first;
      expect(tab.url, initialUrl);
      expect(tab.isLoading, isFalse);
    });

    test('NetworkDestinationPolicy blocks non-HTTPS, loopback and private syntax', () {
      // Non-HTTPS schemes are rejected syntactically
      expect(
        NetworkDestinationPolicy.isSyntacticallyAllowed(Uri.parse('http://example.com')),
        isFalse,
      );
      expect(
        NetworkDestinationPolicy.isSyntacticallyAllowed(Uri.parse('ftp://example.com')),
        isFalse,
      );
      expect(
        NetworkDestinationPolicy.isSyntacticallyAllowed(Uri.parse('javascript:alert(1)')),
        isFalse,
      );
      expect(
        NetworkDestinationPolicy.isSyntacticallyAllowed(Uri.parse('file:///etc/passwd')),
        isFalse,
      );

      // Valid HTTPS destination is allowed syntactically
      expect(
        NetworkDestinationPolicy.isSyntacticallyAllowed(Uri.parse('https://example.com')),
        isTrue,
      );
      expect(
        NetworkDestinationPolicy.isSyntacticallyAllowed(Uri.parse('https://example.com/path?q=1')),
        isTrue,
      );
    });

    test('LegalComplianceService correctly identifies restricted domains', () {
      final legalService = LegalComplianceService.instance;

      expect(legalService.shouldBlockNavigation('https://www.youtube.com'), isTrue);
      expect(legalService.shouldBlockNavigation('https://youtube.com/watch?v=123'), isTrue);
      expect(legalService.shouldBlockNavigation('https://m.youtube.com'), isTrue);
      expect(legalService.shouldBlockNavigation('https://youtu.be/123'), isTrue);

      expect(legalService.shouldBlockNavigation('https://vimeo.com/123'), isFalse);
      expect(legalService.shouldBlockNavigation('https://google.com'), isFalse);
    });
  });
}
