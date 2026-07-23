import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';
import 'package:audio_service/audio_service.dart';
import 'package:video_downloader_app/features/player/services/audio_handler.dart';

final playerProvider = Provider<Player>((ref) {
  final player = Player();
  
  // Initialize audio service for lock screen controls
  _initAudioService(player);
  
  ref.onDispose(() {
    player.dispose();
  });
  
  return player;
});

Future<void> _initAudioService(Player player) async {
  try {
    await AudioService.init(
      builder: () => MediaKitAudioHandler(player),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.example.video_downloader_app.channel.audio',
        androidNotificationChannelName: 'Audio Playback',
        androidNotificationOngoing: true,
      ),
    );
  } catch (e) {
    // Already initialized or error
  }
}
