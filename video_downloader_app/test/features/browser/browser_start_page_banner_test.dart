import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/browser_screen.dart';
import 'package:video_downloader_app/features/browser/providers/tabs_provider.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/models/tab_instance.dart';

class _HomepageTabsNotifier extends TabsNotifier {
  @override
  List<TabInstance> build() => [TabInstance(id: 'home', url: 'homepage')];
}

class _HomepageActiveTabNotifier extends ActiveTabIdNotifier {
  @override
  String? build() => 'home';
}

class _ProSubscriptionNotifier extends SubscriptionNotifier {
  @override
  SubscriptionState build() => const SubscriptionState(isPro: true);
}

class _EmptyDownloadsNotifier extends DownloadsListNotifier {
  @override
  List<DownloadTask> build() => const [];
}

void main() {
  testWidgets(
    'start page follows the active theme and never shows a fake ad to Pro',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const surface = Color(0xFF102A43);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tabsProvider.overrideWith(_HomepageTabsNotifier.new),
            activeTabIdProvider.overrideWith(_HomepageActiveTabNotifier.new),
            subscriptionProvider.overrideWith(_ProSubscriptionNotifier.new),
            downloadsListProvider.overrideWith(_EmptyDownloadsNotifier.new),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xFF4F46E5),
                brightness: Brightness.dark,
              ).copyWith(surface: surface),
            ),
            home: const MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(2)),
              child: BrowserScreen(),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        surface,
      );
      expect(find.text('Banner Quảng Cáo'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
