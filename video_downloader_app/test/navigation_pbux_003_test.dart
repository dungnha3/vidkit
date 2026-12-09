import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/app.dart';
import 'package:video_downloader_app/features/browser/bookmarks_screen.dart';
import 'package:video_downloader_app/features/browser/history_screen.dart';
import 'package:video_downloader_app/features/downloads/paste_and_download_screen.dart';
import 'package:video_downloader_app/features/player/player_screen.dart';
import 'package:video_downloader_app/features/settings/help_screen.dart';
import 'package:video_downloader_app/features/settings/settings_screen.dart';
import 'package:video_downloader_app/features/settings/subscription_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';

void main() {
  group('PBUX-003 Navigation Resolution', () {
    test('onGenerateAppRoute resolves all registered application routes', () {
      final settingsRoute = onGenerateAppRoute(
        const RouteSettings(name: '/settings'),
      );
      expect(settingsRoute, isA<MaterialPageRoute<dynamic>>());
      expect(
        (settingsRoute as MaterialPageRoute<dynamic>).builder(
          _MockBuildContext(),
        ),
        isA<SettingsScreen>(),
      );

      final subscriptionRoute = onGenerateAppRoute(
        const RouteSettings(name: '/subscription'),
      );
      expect(subscriptionRoute, isA<MaterialPageRoute<dynamic>>());
      expect(
        (subscriptionRoute as MaterialPageRoute<dynamic>).builder(
          _MockBuildContext(),
        ),
        isA<SubscriptionScreen>(),
      );

      final historyRoute = onGenerateAppRoute(
        const RouteSettings(name: '/history'),
      );
      expect(historyRoute, isA<MaterialPageRoute<dynamic>>());
      expect(
        (historyRoute as MaterialPageRoute<dynamic>).builder(_MockBuildContext()),
        isA<HistoryScreen>(),
      );

      final bookmarksRoute = onGenerateAppRoute(
        const RouteSettings(name: '/bookmarks'),
      );
      expect(bookmarksRoute, isA<MaterialPageRoute<dynamic>>());
      expect(
        (bookmarksRoute as MaterialPageRoute<dynamic>).builder(_MockBuildContext()),
        isA<BookmarksScreen>(),
      );

      final helpRoute = onGenerateAppRoute(const RouteSettings(name: '/help'));
      expect(helpRoute, isA<MaterialPageRoute<dynamic>>());
      expect(
        (helpRoute as MaterialPageRoute<dynamic>).builder(_MockBuildContext()),
        isA<HelpScreen>(),
      );

      final pasteRoute = onGenerateAppRoute(
        const RouteSettings(
          name: '/paste-download',
          arguments: 'https://example.com/video.mp4',
        ),
      );
      expect(pasteRoute, isA<MaterialPageRoute<dynamic>>());
      final pasteWidget = (pasteRoute as MaterialPageRoute<dynamic>).builder(
        _MockBuildContext(),
      );
      expect(pasteWidget, isA<PasteAndDownloadScreen>());
      expect(
        (pasteWidget as PasteAndDownloadScreen).initialUrl,
        equals('https://example.com/video.mp4'),
      );

      final playerRoute = onGenerateAppRoute(
        const RouteSettings(
          name: '/player',
          arguments: <String, dynamic>{
            'filePath': '/storage/sample.mp4',
            'title': 'Sample Video',
            'initialIndex': 0,
          },
        ),
      );
      expect(playerRoute, isA<MaterialPageRoute<dynamic>>());
      final playerWidget = (playerRoute as MaterialPageRoute<dynamic>).builder(
        _MockBuildContext(),
      );
      expect(playerWidget, isA<PlayerScreen>());
      expect((playerWidget as PlayerScreen).filePath, equals('/storage/sample.mp4'));
      expect(playerWidget.title, equals('Sample Video'));

      final unknownRoute = onGenerateAppRoute(
        const RouteSettings(name: '/unknown'),
      );
      expect(unknownRoute, isNull);
    });

    testWidgets(
      'nested Tab Navigator delegates named routes to onGenerateAppRoute instead of creating duplicate root screens',
      (tester) async {
        final navKey = GlobalKey<NavigatorState>();

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: Navigator(
                  key: navKey,
                  onGenerateRoute: (route) {
                    if (route.name == '/' || route.name == null) {
                      return MaterialPageRoute(
                        settings: route,
                        builder: (_) => const Text('RootTabScreen'),
                      );
                    }
                    return onGenerateAppRoute(route);
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('RootTabScreen'), findsOneWidget);
        expect(find.byType(HelpScreen), findsNothing);

        // Push named route on the nested navigator
        navKey.currentState!.pushNamed('/help');
        await tester.pumpAndSettle();

        // Must resolve to HelpScreen, NOT another RootTabScreen
        expect(find.byType(HelpScreen), findsOneWidget);
        expect(find.text('RootTabScreen'), findsNothing);

        // Pop back to root tab screen
        navKey.currentState!.pop();
        await tester.pumpAndSettle();
        expect(find.text('RootTabScreen'), findsOneWidget);
        expect(find.byType(HelpScreen), findsNothing);
      },
    );

    testWidgets(
      'rootNavigator pushes routes over nested tab Navigator stack',
      (tester) async {
        final nestedNavKey = GlobalKey<NavigatorState>();
        late BuildContext tabContext;

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              onGenerateRoute: onGenerateAppRoute,
              home: Scaffold(
                body: Navigator(
                  key: nestedNavKey,
                  onGenerateRoute: (route) {
                    return MaterialPageRoute(
                      settings: route,
                      builder: (ctx) {
                        tabContext = ctx;
                        return const Text('TabContent');
                      },
                    );
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('TabContent'), findsOneWidget);

        // From within tab context, pushing with rootNavigator: true resolves on root MaterialApp
        Navigator.of(tabContext, rootNavigator: true).pushNamed('/help');
        await tester.pumpAndSettle();

        expect(find.byType(HelpScreen), findsOneWidget);

        // Popping root navigator restores TabContent
        Navigator.of(nestedNavKey.currentContext!, rootNavigator: true).pop();
        await tester.pumpAndSettle();

        expect(find.text('TabContent'), findsOneWidget);
        expect(find.byType(HelpScreen), findsNothing);
      },
    );

    test('resolveIncomingShareTarget validates media paths and URLs', () async {
      final tempDir = await Directory.systemTemp.createTemp('share-route-');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final video = File('${tempDir.path}/clip.mp4')..writeAsBytesSync([1, 2, 3]);
      final audio = File('${tempDir.path}/song.m4a')..writeAsBytesSync([4, 5, 6]);
      final text = File('${tempDir.path}/notes.txt')..writeAsStringSync('hi');

      final videoDest = await resolveIncomingShareTarget(video.path);
      expect(videoDest?.type, IncomingShareDestinationType.player);
      expect(videoDest?.title, 'clip.mp4');

      final audioDest = await resolveIncomingShareTarget(audio.uri.toString());
      expect(audioDest?.type, IncomingShareDestinationType.player);
      expect(audioDest?.title, 'song.m4a');

      final urlDest = await resolveIncomingShareTarget(
        'https://example.com/watch?v=1',
      );
      expect(urlDest?.type, IncomingShareDestinationType.pasteDownload);
      expect(urlDest?.target, 'https://example.com/watch?v=1');

      expect(await resolveIncomingShareTarget(text.path), isNull);
      expect(
        await resolveIncomingShareTarget('${tempDir.path}/missing.mp4'),
        isNull,
      );
      expect(await resolveIncomingShareTarget('../relative.mp4'), isNull);
      expect(
        await resolveIncomingShareTarget('content://media/external/file/1'),
        isNull,
      );
    });
  });
}

class _MockBuildContext extends Fake implements BuildContext {}
