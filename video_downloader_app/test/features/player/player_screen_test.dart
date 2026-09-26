import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit/media_kit.dart';
import 'package:mocktail/mocktail.dart';
import 'package:video_downloader_app/features/player/player_screen.dart';
import 'package:video_downloader_app/features/player/providers/player_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';

class _MockPlayer extends Mock implements Player {}

class _MockPlayerStream extends Mock implements PlayerStream {}

void main() {
  setUpAll(() {
    registerFallbackValue(Media('test.mp4'));
    registerFallbackValue(Duration.zero);
  });

  testWidgets('More opens playback-speed controls and applies selection', (
    tester,
  ) async {
    final harness = _PlayerHarness();
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.build());
    await tester.pump();
    harness.bufferingController.add(false);
    await tester.pump();

    await tester.tap(find.byTooltip('More playback options'));
    await tester.pumpAndSettle();

    expect(find.text('Playback speed'), findsOneWidget);
    expect(find.byKey(const ValueKey('player-speed-1.5')), findsOneWidget);
    await tester.ensureVisible(find.text('1.5×'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1.5×'));
    await tester.pumpAndSettle();

    verify(() => harness.player.setRate(1.5)).called(1);
  });

  testWidgets('playback error replaces loading with retryable feedback', (
    tester,
  ) async {
    final harness = _PlayerHarness(buffering: true);
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.build());
    await tester.pump();

    expect(find.text('Loading video…'), findsOneWidget);

    harness.errorController.add('decoder failed');
    await tester.pump();

    expect(find.text('Could not play this video'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Loading video…'), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, 'Try again'));
    await tester.pump();

    verify(() => harness.player.open(any(), play: false)).called(2);
    verify(() => harness.player.play()).called(2);
  });

  testWidgets('central play action is labelled and keeps its callback', (
    tester,
  ) async {
    final harness = _PlayerHarness();
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.build());
    await tester.pump();
    harness.bufferingController.add(false);
    harness.playingController.add(false);
    await tester.pump();

    final playAction = find.byTooltip('Play');
    expect(playAction, findsOneWidget);
    expect(find.byKey(const ValueKey('player-play-button')), findsOneWidget);
    await tester.tap(playAction);
    await tester.pump();

    verify(() => harness.player.playOrPause()).called(1);
  });

  testWidgets('seek control remains accessible at 320dp and 200% text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final harness = _PlayerHarness();
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.build(textScale: 2));
    await tester.pump();
    harness.bufferingController.add(false);
    harness.playingController.add(false);
    harness.positionController.add(const Duration(seconds: 30));
    harness.durationController.add(const Duration(minutes: 2));
    await tester.pump();

    expect(find.bySemanticsLabel('Playback position'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('player-controls-overlay')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('player-progress-panel')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _PlayerHarness {
  _PlayerHarness({this.buffering = false}) {
    when(() => player.stream).thenReturn(stream);
    when(
      () => player.state,
    ).thenReturn(PlayerState(buffering: buffering, rate: 1.0));
    when(() => stream.playing).thenAnswer((_) => playingController.stream);
    when(() => stream.playlist).thenAnswer((_) => playlistController.stream);
    when(() => stream.videoParams).thenAnswer((_) => videoParamsController.stream);
    when(() => stream.position).thenAnswer((_) => positionController.stream);
    when(() => stream.duration).thenAnswer((_) => durationController.stream);
    when(() => stream.buffering).thenAnswer((_) => bufferingController.stream);
    when(() => stream.error).thenAnswer((_) => errorController.stream);
    when(() => stream.rate).thenAnswer((_) => rateController.stream);
    when(
      () => player.open(any(), play: any(named: 'play')),
    ).thenAnswer((_) async {});
    when(() => player.play()).thenAnswer((_) async {});
    when(() => player.playOrPause()).thenAnswer((_) async {});
    when(() => player.seek(any())).thenAnswer((_) async {});
    when(() => player.setRate(any())).thenAnswer((_) async {});
  }

  final bool buffering;
  final player = _MockPlayer();
  final stream = _MockPlayerStream();
  final playingController = StreamController<bool>.broadcast();
  final playlistController = StreamController<Playlist>.broadcast();
  final videoParamsController = StreamController<VideoParams>.broadcast();
  final positionController = StreamController<Duration>.broadcast();
  final durationController = StreamController<Duration>.broadcast();
  final bufferingController = StreamController<bool>.broadcast();
  final errorController = StreamController<String>.broadcast();
  final rateController = StreamController<double>.broadcast();

  Widget build({double textScale = 1}) {
    return ProviderScope(
      overrides: [playerProvider.overrideWithValue(player)],
      child: MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: const PlayerScreen(
            filePath: 'test.mp4',
            videoSurface: SizedBox.expand(),
          ),
        ),
      ),
    );
  }

  Future<void> dispose() async {
    await playingController.close();
    await playlistController.close();
    await videoParamsController.close();
    await positionController.close();
    await durationController.close();
    await bufferingController.close();
    await errorController.close();
    await rateController.close();
  }
}
