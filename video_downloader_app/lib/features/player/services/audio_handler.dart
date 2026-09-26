import 'package:audio_service/audio_service.dart';
import 'package:media_kit/media_kit.dart';

class MediaKitAudioHandler extends BaseAudioHandler {
  final Player player;

  MediaKitAudioHandler(this.player) {
    player.stream.playing.listen((playing) {
      if (playing) {
        playbackState.add(
          playbackState.value.copyWith(
            playing: true,
            controls: [
              MediaControl.skipToPrevious,
              MediaControl.pause,
              MediaControl.skipToNext,
            ],
            systemActions: const {MediaAction.seek},
          ),
        );
      } else {
        playbackState.add(
          playbackState.value.copyWith(
            playing: false,
            controls: [
              MediaControl.skipToPrevious,
              MediaControl.play,
              MediaControl.skipToNext,
            ],
            systemActions: const {MediaAction.seek},
          ),
        );
      }
    });

    player.stream.position.listen((position) {
      playbackState.add(playbackState.value.copyWith(updatePosition: position));
    });

    player.stream.playlist.listen((playlist) {
      final index = playlist.index;
      if (index >= 0 && index < playlist.medias.length) {
        final media = playlist.medias[index];
        final uri = media.uri;
        if (uri.contains('vault_plain_') || uri.contains('.vault_')) {
          // Protected Vault media must not publish metadata to lock-screen controls
          mediaItem.add(null);
          return;
        }
        final title = uri.split('/').last;
        mediaItem.add(
          MediaItem(
            id: uri,
            album: 'VidKit - Video Downloader & Tool',
            title: title,
          ),
        );
      } else {
        mediaItem.add(null);
      }
    });
  }

  @override
  Future<void> play() async => player.play();

  @override
  Future<void> pause() async => player.pause();

  @override
  Future<void> skipToNext() async => player.next();

  @override
  Future<void> skipToPrevious() async => player.previous();

  @override
  Future<void> seek(Duration position) async => player.seek(position);
}
