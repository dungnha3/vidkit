import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit/media_kit.dart';
import 'package:mocktail/mocktail.dart';
import 'package:video_downloader_app/features/player/player_screen.dart';
import 'package:video_downloader_app/features/player/models/playlist.dart'
    as app_playlist;
import 'package:video_downloader_app/features/player/playlist_screen.dart';
import 'package:video_downloader_app/features/player/providers/player_provider.dart';
import 'package:video_downloader_app/features/player/providers/playlist_provider.dart';
import 'package:video_downloader_app/features/player/playlist_media_resolver.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/media_file_type.dart';

class _MockPlayer extends Mock implements Player {}

class _MockPlayerStream extends Mock implements PlayerStream {}

class _FixedPlaylistsNotifier extends PlaylistNotifier {
  _FixedPlaylistsNotifier(this.playlists);

  final List<app_playlist.Playlist> playlists;

  @override
  PlaylistCollectionState build() => PlaylistCollectionState.ready(playlists);
}

void main() {
  setUpAll(() {
    registerFallbackValue(Media('test.mp4'));
  });

  testWidgets(
    'PBUX-032: closing Player while open is pending never starts playback',
    (tester) async {
      final player = _MockPlayer();
      final stream = _MockPlayerStream();
      final openCompleter = Completer<void>();
      final playing = StreamController<bool>.broadcast();
      final playlist = StreamController<Playlist>.broadcast();
      final videoParams = StreamController<VideoParams>.broadcast();
      final position = StreamController<Duration>.broadcast();
      final duration = StreamController<Duration>.broadcast();
      final rate = StreamController<double>.broadcast();
      final buffering = StreamController<bool>.broadcast();
      final errors = StreamController<String>.broadcast();
      addTearDown(() async {
        await playing.close();
        await playlist.close();
        await videoParams.close();
        await position.close();
        await duration.close();
        await rate.close();
        await buffering.close();
        await errors.close();
      });

      when(() => player.stream).thenReturn(stream);
      when(() => player.state).thenReturn(const PlayerState());
      when(() => stream.playing).thenAnswer((_) => playing.stream);
      when(() => stream.playlist).thenAnswer((_) => playlist.stream);
      when(() => stream.videoParams).thenAnswer((_) => videoParams.stream);
      when(() => stream.position).thenAnswer((_) => position.stream);
      when(() => stream.duration).thenAnswer((_) => duration.stream);
      when(() => stream.rate).thenAnswer((_) => rate.stream);
      when(() => stream.buffering).thenAnswer((_) => buffering.stream);
      when(() => stream.error).thenAnswer((_) => errors.stream);
      when(() => player.open(any(), play: any(named: 'play'))).thenAnswer((_) {
        return openCompleter.future;
      });
      when(() => player.play()).thenAnswer((_) async {});
      when(() => player.stop()).thenAnswer((_) async {});

      await tester.pumpWidget(
        ProviderScope(
          overrides: [playerProvider.overrideWithValue(player)],
          child: MaterialApp(
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const PlayerScreen(
                          filePath: 'test.mp4',
                          videoSurface: SizedBox.expand(),
                        ),
                      ),
                    );
                  },
                  child: const Text('Open player'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open player'));
      await tester.pump();

      verify(() => player.open(any(), play: false)).called(1);
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pump();

      openCompleter.complete();
      await tester.pump();

      verifyNever(() => player.play());
    },
  );

  test(
    'PBUX-033: resolver filters missing local paths and remaps selection',
    () async {
      final directory = await Directory.systemTemp.createTemp('pbux-033-');
      addTearDown(() => directory.delete(recursive: true));
      final first = File('${directory.path}${Platform.pathSeparator}first.mp4');
      final last = File('${directory.path}${Platform.pathSeparator}last.mp4');
      await first.writeAsBytes([1]);
      await last.writeAsBytes([2]);

      final result = await resolvePlaylistMedia([
        first.path,
        '${directory.path}${Platform.pathSeparator}missing.mp4',
        last.path,
      ], selectedIndex: 2);

      expect(result.playablePaths, [first.path, last.path]);
      expect(result.selectedIndex, 1);
      expect(result.missingPaths, hasLength(1));
      expect(result.allMissing, isFalse);
    },
  );

  test(
    'PBUX-033: resolver reports all-missing playlist without a retryable list',
    () async {
      final result = await resolvePlaylistMedia(const [
        '/not/available/one.mp4',
        '/not/available/two.mp4',
      ]);

      expect(result.playablePaths, isEmpty);
      expect(result.allMissing, isTrue);
      expect(result.selectedIndex, isNull);
    },
  );

  testWidgets(
    'PBUX-033: all-missing playlist stays on detail with recovery copy',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            playlistsProvider.overrideWith(
              () => _FixedPlaylistsNotifier([
                app_playlist.Playlist(
                  id: 'missing',
                  name: 'Missing list',
                  filePaths: ['/not/available/video.mp4'],
                ),
              ]),
            ),
          ],
          child: MaterialApp(
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: PlaylistDetailScreen(
              playlistId: 'missing',
              resolveMediaOverride: (_, {selectedIndex}) async =>
                  const PlaylistMediaResolution(
                    playablePaths: [],
                    missingPaths: ['/not/available/video.mp4'],
                    selectedIndex: null,
                  ),
            ),
          ),
        ),
      );
      await tester.pump();

      tester
          .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.play_arrow))
          .onPressed!();
      await tester.pump();
      await tester.pump();

      expect(find.byType(PlayerScreen), findsNothing);
      expect(find.textContaining('No playable files'), findsOneWidget);
    },
  );

  testWidgets(
    'PBUX-034: playlist controls follow current index and retry target',
    (tester) async {
      final player = _MockPlayer();
      final stream = _MockPlayerStream();
      final playlist = StreamController<Playlist>.broadcast();
      final videoParams = StreamController<VideoParams>.broadcast();
      final playing = StreamController<bool>.broadcast();
      final position = StreamController<Duration>.broadcast();
      final duration = StreamController<Duration>.broadcast();
      final rate = StreamController<double>.broadcast();
      final buffering = StreamController<bool>.broadcast();
      final errors = StreamController<String>.broadcast();
      addTearDown(() async {
        await playlist.close();
        await videoParams.close();
        await playing.close();
        await position.close();
        await duration.close();
        await rate.close();
        await buffering.close();
        await errors.close();
      });
      when(() => player.stream).thenReturn(stream);
      when(() => player.state).thenReturn(const PlayerState());
      when(() => stream.playlist).thenAnswer((_) => playlist.stream);
      when(() => stream.videoParams).thenAnswer((_) => videoParams.stream);
      when(() => stream.playing).thenAnswer((_) => playing.stream);
      when(() => stream.position).thenAnswer((_) => position.stream);
      when(() => stream.duration).thenAnswer((_) => duration.stream);
      when(() => stream.rate).thenAnswer((_) => rate.stream);
      when(() => stream.buffering).thenAnswer((_) => buffering.stream);
      when(() => stream.error).thenAnswer((_) => errors.stream);
      when(
        () => player.open(any(), play: any(named: 'play')),
      ).thenAnswer((_) async {});
      when(() => player.play()).thenAnswer((_) async {});
      when(() => player.previous()).thenAnswer((_) async {});
      when(() => player.next()).thenAnswer((_) async {});

      await tester.pumpWidget(
        ProviderScope(
          overrides: [playerProvider.overrideWithValue(player)],
          child: MaterialApp(
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const PlayerScreen(
              playlistPaths: [
                'https://example.com/one.mp3',
                'https://example.com/two.mp3',
              ],
              title: 'Road trip',
              videoSurface: SizedBox.expand(),
            ),
          ),
        ),
      );
      await tester.pump();
      playlist.add(
        Playlist([
          Media('https://example.com/one.mp3'),
          Media('https://example.com/two.mp3'),
        ], index: 1),
      );
      await tester.pump();

      expect(find.text('2 of 2: two.mp3'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, Icons.skip_previous),
            )
            .onPressed,
        isNotNull,
      );
      expect(
        tester
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, Icons.skip_next),
            )
            .onPressed,
        isNull,
      );

      playlist.add(Playlist(const [], index: 0));
      await tester.pump();
      expect(find.text('2 of 2: two.mp3'), findsNothing);
      expect(
        tester
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, Icons.skip_previous),
            )
            .onPressed,
        isNull,
      );

      playlist.add(
        Playlist([
          Media('https://example.com/one.mp3'),
          Media('https://example.com/two.mp3'),
        ], index: 1),
      );
      await tester.pump();

      errors.add('decoder failed');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Try again'));
      await tester.pump();
      final calls = verify(
        () => player.open(captureAny<Playable>(), play: false),
      ).captured;
      expect((calls.last as Playlist).index, 1);
    },
  );

  testWidgets('PBUX-035: PiP is visual-media-only and rejection is visible', (
    tester,
  ) async {
    expect(
      MediaFileClassifier.classifyPath('https://example.com/video.mp4'),
      MediaFileType.video,
    );
    final player = _MockPlayer();
    final stream = _MockPlayerStream();
    final playing = StreamController<bool>.broadcast();
    final position = StreamController<Duration>.broadcast();
    final duration = StreamController<Duration>.broadcast();
    final rate = StreamController<double>.broadcast();
    final buffering = StreamController<bool>.broadcast();
    final errors = StreamController<String>.broadcast();
    final playlist = StreamController<Playlist>.broadcast();
    final videoParams = StreamController<VideoParams>.broadcast();
    addTearDown(() async {
      await playing.close();
      await position.close();
      await duration.close();
      await rate.close();
      await buffering.close();
      await errors.close();
      await playlist.close();
      await videoParams.close();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('com.example.video_downloader_app/pip'),
            null,
          );
    });
    when(() => player.stream).thenReturn(stream);
    when(() => player.state).thenReturn(const PlayerState());
    when(() => stream.playing).thenAnswer((_) => playing.stream);
    when(() => stream.position).thenAnswer((_) => position.stream);
    when(() => stream.duration).thenAnswer((_) => duration.stream);
    when(() => stream.rate).thenAnswer((_) => rate.stream);
    when(() => stream.buffering).thenAnswer((_) => buffering.stream);
    when(() => stream.error).thenAnswer((_) => errors.stream);
    when(() => stream.playlist).thenAnswer((_) => playlist.stream);
    when(() => stream.videoParams).thenAnswer((_) => videoParams.stream);
    when(
      () => player.open(any(), play: any(named: 'play')),
    ).thenAnswer((_) async {});
    when(() => player.play()).thenAnswer((_) async {});

    final channel = const MethodChannel('com.example.video_downloader_app/pip');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'isPipSupported') return true;
          if (call.method == 'enterPip') return false;
          return null;
        });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [playerProvider.overrideWithValue(player)],
        child: MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const PlayerScreen(
            filePath: 'video.mp4',
            videoSurface: SizedBox.expand(),
            pipSupportedOverride: true,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    videoParams.add(const VideoParams(w: 1920, h: 1080));
    await tester.pump();

    expect(find.byTooltip('Picture in picture'), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, Icons.picture_in_picture_alt),
          )
          .onPressed,
      isNotNull,
    );
    tester
        .widget<IconButton>(
          find.widgetWithIcon(IconButton, Icons.picture_in_picture_alt),
        )
        .onPressed!();
    await tester.pump();
    expect(
      find.text('Picture in picture is unavailable right now.'),
      findsOneWidget,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [playerProvider.overrideWithValue(player)],
        child: MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const PlayerScreen(
            filePath: 'https://example.com/song.mp3',
            videoSurface: SizedBox.expand(),
            pipSupportedOverride: true,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byTooltip('Picture in picture'), findsNothing);
  });
}
