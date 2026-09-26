import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:media_kit/media_kit.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/player/player_screen.dart';
import 'package:video_downloader_app/features/player/providers/player_provider.dart';
import 'package:video_downloader_app/features/player/services/audio_handler.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/services/vault_service.dart';

import '../helpers/pump_app.dart';

class _MockPlayer extends Mock implements Player {}
class _MockPlayerStream extends Mock implements PlayerStream {}
class _FakePlayable extends Fake implements Playable {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(_FakePlayable());
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('PBUX-031 Vault Lifecycle & Privacy Protection', () {
    test('cleanupStalePlaintextAndStagingFiles removes temporary & staging files', () async {
      final tempDir = await Directory.systemTemp.createTemp('pbux_031_cache_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      // Create test files
      final plainFile = File('${tempDir.path}/vault_plain_12345.mp4')
        ..writeAsStringSync('decrypted content');
      final restoreStagingFile = File('${tempDir.path}/.vault_restore_67890.mp4')
        ..writeAsStringSync('staging restore content');
      final vaultDir = Directory('${tempDir.path}/.vault_files')
        ..createSync(recursive: true);
      final encryptStagingFile = File(
        '${vaultDir.path}/.vault_encrypt_24680_secret.mp4.enc',
      )..writeAsStringSync('interrupted encryption bytes');
      final encryptedUserFile = File('${vaultDir.path}/secret.mp4.enc')
        ..writeAsStringSync('complete encrypted file');
      final nonVaultFile = File('${tempDir.path}/regular_file.mp4')
        ..writeAsStringSync('regular content');

      expect(plainFile.existsSync(), isTrue);
      expect(restoreStagingFile.existsSync(), isTrue);
      expect(encryptStagingFile.existsSync(), isTrue);
      expect(encryptedUserFile.existsSync(), isTrue);
      expect(nonVaultFile.existsSync(), isTrue);

      // Method channel mock for path_provider
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (MethodCall methodCall) async {
          return tempDir.path;
        },
      );

      await VaultService.cleanupStalePlaintextAndStagingFiles();

      expect(plainFile.existsSync(), isFalse);
      expect(restoreStagingFile.existsSync(), isFalse);
      expect(encryptStagingFile.existsSync(), isFalse);
      expect(encryptedUserFile.existsSync(), isTrue);
      expect(nonVaultFile.existsSync(), isTrue);
    });

    test('MediaKitAudioHandler suppresses metadata for vault files', () async {
      final player = _MockPlayer();
      final stream = _MockPlayerStream();

      final playingController = StreamController<bool>.broadcast();
      final positionController = StreamController<Duration>.broadcast();
      final playlistController = StreamController<Playlist>.broadcast();

      when(() => player.stream).thenReturn(stream);
      when(() => stream.playing).thenAnswer((_) => playingController.stream);
      when(() => stream.position).thenAnswer((_) => positionController.stream);
      when(() => stream.playlist).thenAnswer((_) => playlistController.stream);

      final handler = MediaKitAudioHandler(player);

      // 1. Send normal media file -> handler publishes MediaItem
      playlistController.add(
        Playlist([Media('/storage/downloads/song.mp3')], index: 0),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(handler.mediaItem.value, isNotNull);
      expect(handler.mediaItem.value?.title, 'song.mp3');

      // 2. Send vault plaintext file -> handler clears/suppresses MediaItem
      playlistController.add(
        Playlist([Media('/cache/vault_plain_99999_nonce.mp3')], index: 0),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(handler.mediaItem.value, isNull);

      // 3. Send vault encrypted file -> handler clears/suppresses MediaItem
      playlistController.add(
        Playlist([Media('/storage/.vault_files/secret.enc')], index: 0),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(handler.mediaItem.value, isNull);

      await playingController.close();
      await positionController.close();
      await playlistController.close();
    });

    test('VaultAccessController.onVaultLockedOrRevoked triggers on revocation', () async {
      var revokedCalled = false;
      VaultAccessController.onVaultLockedOrRevoked = () {
        revokedCalled = true;
      };
      addTearDown(() {
        VaultAccessController.onVaultLockedOrRevoked = null;
      });

      // Initialize PIN and unlock vault
      await VaultService.initializePin('1234');
      final authResult = await VaultAccessController.instance.authenticatePin('1234');
      expect(authResult, VaultPinAuthentication.real);
      expect(VaultAccessController.instance.isUnlocked, isTrue);

      // Locking revokes access and triggers callback
      VaultAccessController.instance.lock();

      expect(revokedCalled, isTrue);
      expect(VaultAccessController.instance.isUnlocked, isFalse);
    });

    testWidgets('PlayerScreen with isSensitive stops player on dispose and lifecycle changes', (tester) async {
      final player = _MockPlayer();
      final stream = _MockPlayerStream();

      final playingController = StreamController<bool>.broadcast();
      final positionController = StreamController<Duration>.broadcast();
      final durationController = StreamController<Duration>.broadcast();
      final bufferingController = StreamController<bool>.broadcast();
      final errorController = StreamController<String>.broadcast();
      final rateController = StreamController<double>.broadcast();
      final playlistController = StreamController<Playlist>.broadcast();
      final videoParamsController = StreamController<VideoParams>.broadcast();

      when(() => player.stream).thenReturn(stream);
      when(() => player.state).thenReturn(const PlayerState(rate: 1.0));
      when(() => stream.playing).thenAnswer((_) => playingController.stream);
      when(() => stream.position).thenAnswer((_) => positionController.stream);
      when(() => stream.duration).thenAnswer((_) => durationController.stream);
      when(() => stream.buffering).thenAnswer((_) => bufferingController.stream);
      when(() => stream.error).thenAnswer((_) => errorController.stream);
      when(() => stream.rate).thenAnswer((_) => rateController.stream);
      when(() => stream.playlist).thenAnswer((_) => playlistController.stream);
      when(() => stream.videoParams).thenAnswer((_) => videoParamsController.stream);
      when(() => player.open(any(), play: any(named: 'play'))).thenAnswer((_) async {});
      when(() => player.play()).thenAnswer((_) async {});
      when(() => player.stop()).thenAnswer((_) async {});

      // Mount PlayerScreen with isSensitive: true
      await tester.pumpApp(
        const PlayerScreen(
          filePath: '/cache/vault_plain_123.mp4',
          isSensitive: true,
          videoSurface: SizedBox(),
        ),
        overrides: [
          playerProvider.overrideWithValue(player),
        ],
      );
      await tester.pump();

      // Trigger app inactive lifecycle -> sensitive player stops
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();

      verify(() => player.stop()).called(greaterThanOrEqualTo(1));

      // Unmount / pop screen -> sensitive player stops on dispose
      await tester.pumpApp(
        const SizedBox(),
        overrides: [
          playerProvider.overrideWithValue(player),
        ],
      );
      await tester.pump();

      verify(() => player.stop()).called(greaterThanOrEqualTo(1));

      await playingController.close();
      await positionController.close();
      await durationController.close();
      await bufferingController.close();
      await errorController.close();
      await rateController.close();
      await playlistController.close();
      await videoParamsController.close();
    });

    testWidgets('delayed open cannot call play if PlayerScreen is disposed before open completes', (tester) async {
      final player = _MockPlayer();
      final stream = _MockPlayerStream();

      final playingController = StreamController<bool>.broadcast();
      final positionController = StreamController<Duration>.broadcast();
      final durationController = StreamController<Duration>.broadcast();
      final bufferingController = StreamController<bool>.broadcast();
      final errorController = StreamController<String>.broadcast();
      final rateController = StreamController<double>.broadcast();
      final playlistController = StreamController<Playlist>.broadcast();
      final videoParamsController = StreamController<VideoParams>.broadcast();

      final openCompleter = Completer<void>();

      when(() => player.stream).thenReturn(stream);
      when(() => player.state).thenReturn(const PlayerState(rate: 1.0));
      when(() => stream.playing).thenAnswer((_) => playingController.stream);
      when(() => stream.position).thenAnswer((_) => positionController.stream);
      when(() => stream.duration).thenAnswer((_) => durationController.stream);
      when(() => stream.buffering).thenAnswer((_) => bufferingController.stream);
      when(() => stream.error).thenAnswer((_) => errorController.stream);
      when(() => stream.rate).thenAnswer((_) => rateController.stream);
      when(() => stream.playlist).thenAnswer((_) => playlistController.stream);
      when(() => stream.videoParams).thenAnswer((_) => videoParamsController.stream);
      when(() => player.open(any(), play: any(named: 'play'))).thenAnswer((_) => openCompleter.future);
      when(() => player.play()).thenAnswer((_) async {});
      when(() => player.stop()).thenAnswer((_) async {});

      await tester.pumpApp(
        const PlayerScreen(
          filePath: '/cache/vault_plain_delayed.mp4',
          isSensitive: true,
          videoSurface: SizedBox(),
        ),
        overrides: [
          playerProvider.overrideWithValue(player),
        ],
      );
      await tester.pump();

      verify(() => player.open(any(), play: false)).called(1);
      verifyNever(() => player.play());

      // User presses Back / route is popped before open completes
      await tester.pumpApp(
        const SizedBox(),
        overrides: [
          playerProvider.overrideWithValue(player),
        ],
      );
      await tester.pump();

      // Delayed open completes after disposal
      openCompleter.complete();
      await tester.pump();

      // Verification: play() MUST NEVER be called after disposal
      verifyNever(() => player.play());
      verify(() => player.stop()).called(greaterThanOrEqualTo(1));

      await playingController.close();
      await positionController.close();
      await durationController.close();
      await bufferingController.close();
      await errorController.close();
      await rateController.close();
      await playlistController.close();
      await videoParamsController.close();
    });

    testWidgets('delayed open cannot call play if app lifecycle becomes paused/inactive before open completes', (tester) async {
      final player = _MockPlayer();
      final stream = _MockPlayerStream();

      final playingController = StreamController<bool>.broadcast();
      final positionController = StreamController<Duration>.broadcast();
      final durationController = StreamController<Duration>.broadcast();
      final bufferingController = StreamController<bool>.broadcast();
      final errorController = StreamController<String>.broadcast();
      final rateController = StreamController<double>.broadcast();
      final playlistController = StreamController<Playlist>.broadcast();
      final videoParamsController = StreamController<VideoParams>.broadcast();

      final openCompleter = Completer<void>();

      when(() => player.stream).thenReturn(stream);
      when(() => player.state).thenReturn(const PlayerState(rate: 1.0));
      when(() => stream.playing).thenAnswer((_) => playingController.stream);
      when(() => stream.position).thenAnswer((_) => positionController.stream);
      when(() => stream.duration).thenAnswer((_) => durationController.stream);
      when(() => stream.buffering).thenAnswer((_) => bufferingController.stream);
      when(() => stream.error).thenAnswer((_) => errorController.stream);
      when(() => stream.rate).thenAnswer((_) => rateController.stream);
      when(() => stream.playlist).thenAnswer((_) => playlistController.stream);
      when(() => stream.videoParams).thenAnswer((_) => videoParamsController.stream);
      when(() => player.open(any(), play: any(named: 'play'))).thenAnswer((_) => openCompleter.future);
      when(() => player.play()).thenAnswer((_) async {});
      when(() => player.stop()).thenAnswer((_) async {});

      await tester.pumpApp(
        const PlayerScreen(
          filePath: '/cache/vault_plain_delayed2.mp4',
          isSensitive: true,
          videoSurface: SizedBox(),
        ),
        overrides: [
          playerProvider.overrideWithValue(player),
        ],
      );
      await tester.pump();

      verify(() => player.open(any(), play: false)).called(1);
      verifyNever(() => player.play());

      // App is paused before open completes
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();

      // Delayed open completes
      openCompleter.complete();
      await tester.pump();

      // Verification: play() MUST NEVER be called
      verifyNever(() => player.play());
      verify(() => player.stop()).called(greaterThanOrEqualTo(1));

      await playingController.close();
      await positionController.close();
      await durationController.close();
      await bufferingController.close();
      await errorController.close();
      await rateController.close();
      await playlistController.close();
      await videoParamsController.close();
    });

    testWidgets('delayed open cannot call play if Vault is locked/revoked before open completes', (tester) async {
      await VaultService.initializePin('1234');
      await VaultAccessController.instance.authenticatePin('1234');
      expect(VaultAccessController.instance.isUnlocked, isTrue);

      final player = _MockPlayer();
      final stream = _MockPlayerStream();

      final playingController = StreamController<bool>.broadcast();
      final positionController = StreamController<Duration>.broadcast();
      final durationController = StreamController<Duration>.broadcast();
      final bufferingController = StreamController<bool>.broadcast();
      final errorController = StreamController<String>.broadcast();
      final rateController = StreamController<double>.broadcast();
      final playlistController = StreamController<Playlist>.broadcast();
      final videoParamsController = StreamController<VideoParams>.broadcast();

      final openCompleter = Completer<void>();

      when(() => player.stream).thenReturn(stream);
      when(() => player.state).thenReturn(const PlayerState(rate: 1.0));
      when(() => stream.playing).thenAnswer((_) => playingController.stream);
      when(() => stream.position).thenAnswer((_) => positionController.stream);
      when(() => stream.duration).thenAnswer((_) => durationController.stream);
      when(() => stream.buffering).thenAnswer((_) => bufferingController.stream);
      when(() => stream.error).thenAnswer((_) => errorController.stream);
      when(() => stream.rate).thenAnswer((_) => rateController.stream);
      when(() => stream.playlist).thenAnswer((_) => playlistController.stream);
      when(() => stream.videoParams).thenAnswer((_) => videoParamsController.stream);
      when(() => player.open(any(), play: any(named: 'play'))).thenAnswer((_) => openCompleter.future);
      when(() => player.play()).thenAnswer((_) async {});
      when(() => player.stop()).thenAnswer((_) async {});

      await tester.pumpApp(
        const PlayerScreen(
          filePath: '/cache/vault_plain_delayed3.mp4',
          isSensitive: true,
          videoSurface: SizedBox(),
        ),
        overrides: [
          playerProvider.overrideWithValue(player),
        ],
      );
      await tester.pump();

      verify(() => player.open(any(), play: false)).called(1);
      verifyNever(() => player.play());

      // Vault is locked before open completes
      VaultAccessController.instance.lock();
      await tester.pump();

      // Delayed open completes
      openCompleter.complete();
      await tester.pump();

      // Verification: play() MUST NEVER be called
      verifyNever(() => player.play());
      verify(() => player.stop()).called(greaterThanOrEqualTo(1));

      await playingController.close();
      await positionController.close();
      await durationController.close();
      await bufferingController.close();
      await errorController.close();
      await rateController.close();
      await playlistController.close();
      await videoParamsController.close();
    });
  });
}
