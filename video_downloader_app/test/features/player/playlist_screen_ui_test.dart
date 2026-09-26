import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/player/models/playlist.dart';
import 'package:video_downloader_app/features/player/playlist_screen.dart';
import 'package:video_downloader_app/features/player/providers/playlist_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';

import '../../helpers/pump_app.dart';

class _FixedPlaylistsNotifier extends PlaylistNotifier {
  _FixedPlaylistsNotifier(this.playlists);

  final List<Playlist> playlists;

  @override
  PlaylistCollectionState build() => PlaylistCollectionState.ready(playlists);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('empty playlist overview localizes and scrolls at 200% text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpApp(
      const MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(2)),
        child: PlaylistScreen(),
      ),
      locale: const Locale('en'),
      overrides: [
        playlistsProvider.overrideWith(() => _FixedPlaylistsNotifier(const [])),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.text('Playlists'), findsOneWidget);
    expect(find.text('No playlists yet'), findsOneWidget);
    expect(
      find.text('Create one to organize saved audio and video.'),
      findsOneWidget,
    );
    expect(find.byTooltip('Create playlist'), findsOneWidget);
    expect(find.byKey(const ValueKey('playlist-empty-icon')), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(find.text('Danh Sách Phát'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'playlist cards and details use theme roles and localized count',
    (tester) async {
      late Directory directory;
      late File file;
      await tester.runAsync(() async {
        directory = await Directory.systemTemp.createTemp('playlist-ui-');
        file = File('${directory.path}${Platform.pathSeparator}song.mp3');
        await file.writeAsBytes([1]);
      });
      addTearDown(() => directory.delete(recursive: true));

      final scheme =
          ColorScheme.fromSeed(
            seedColor: Colors.teal,
            brightness: Brightness.light,
          ).copyWith(
            onSurface: const Color(0xFF24133D),
            onSurfaceVariant: const Color(0xFF584D68),
          );
      final playlist = Playlist(
        id: 'road-trip',
        name: 'Road trip',
        filePaths: [file.path],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            playlistsProvider.overrideWith(
              () => _FixedPlaylistsNotifier([playlist]),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            theme: ThemeData(colorScheme: scheme),
            home: const PlaylistScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1 item'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('playlist-card-road-trip')),
        findsOneWidget,
      );
      expect(find.byTooltip('Options for Road trip'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('Road trip')).style?.color,
        scheme.onSurface,
      );

      await tester.tap(find.text('Road trip'));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Play playlist'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('playlist-detail-item-song.mp3')),
        findsOneWidget,
      );
      expect(find.byTooltip('Remove song.mp3 from playlist'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('song.mp3')).style?.color,
        scheme.onSurface,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('create playlist dialog localizes its controls', (tester) async {
    await tester.pumpApp(
      const PlaylistScreen(),
      locale: const Locale('en'),
      overrides: [
        playlistsProvider.overrideWith(() => _FixedPlaylistsNotifier(const [])),
      ],
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Create playlist'));
    await tester.pumpAndSettle();

    expect(find.text('Create playlist'), findsOneWidget);
    expect(find.text('Playlist name'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Create'), findsOneWidget);
    expect(
      tester.widget<AlertDialog>(find.byType(AlertDialog)).scrollable,
      isTrue,
    );
  });
}
