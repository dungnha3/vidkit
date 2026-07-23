import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:volume_controller/volume_controller.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/features/player/providers/player_provider.dart';

class PlayerScreen extends ConsumerStatefulWidget {

  const PlayerScreen({
    super.key,
    this.filePath,
    this.playlistPaths,
    this.initialIndex = 0,
    this.title = 'Player',
    this.httpHeaders,
  }) : assert(filePath != null || playlistPaths != null);

  final String? filePath;
  final List<String>? playlistPaths;
  final int initialIndex;
  final String title;
  final Map<String, String>? httpHeaders;

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen> with WidgetsBindingObserver {
  late Player _player;
  late final VideoController _controller;
  static const _pipChannel = MethodChannel('com.example.video_downloader_app/pip');

  // Gesture state
  double _initialBrightness = 0.5;
  double _initialVolume = 0.5;
  Duration _initialPosition = Duration.zero;
  bool _isDragging = false;
  _GestureType _currentGesture = _GestureType.none;
  double _gestureValue = 0;
  double _gestureStartX = 0;
  Timer? _hideOverlayTimer;

  // Overlay visibility
  bool _showControls = true;
  Timer? _hideControlsTimer;
  bool _showOverlay = false;

  // PiP support
  bool _pipSupported = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _player = ref.read(playerProvider);
    _controller = VideoController(_player);
    if (widget.playlistPaths != null && widget.playlistPaths!.isNotEmpty) {
      final medias = widget.playlistPaths!.map((path) => Media(path, httpHeaders: widget.httpHeaders)).toList();
      _player.open(Playlist(medias, index: widget.initialIndex));
    } else if (widget.filePath != null) {
      _player.open(Media(widget.filePath!, httpHeaders: widget.httpHeaders));
    }
    _player.play();
    _initVolume();
    _checkPipSupport();
    _startHideControlsTimer();
  }

  void _startHideControlsTimer() {
    _hideControlsTimer?.cancel();
    _hideControlsTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && _player.state.playing) {
        setState(() => _showControls = false);
      }
    });
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
    if (_showControls) {
      _startHideControlsTimer();
    } else {
      _hideControlsTimer?.cancel();
    }
  }

  Future<void> _initVolume() async {
    try {
      _initialVolume = await VolumeController().getVolume();
    } catch (_) {
      _initialVolume = 0.5;
    }
  }

  Future<void> _checkPipSupport() async {
    try {
      final supported = await _pipChannel.invokeMethod('isPipSupported') as bool? ?? false;
      setState(() => _pipSupported = supported);
    } catch (_) {
      setState(() => _pipSupported = false);
    }
  }

  Future<void> _enterPip() async {
    if (!_pipSupported) return;
    try {
      await _pipChannel.invokeMethod('enterPip', {
        'width': 16,
        'height': 9,
      });
    } catch (e, st) { debugPrint('Swallowed error in ${e.runtimeType}: $e\n$st'); }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      // Keep player active for background audio — no action needed,
      // media_kit continues playback natively
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _hideOverlayTimer?.cancel();
    _hideControlsTimer?.cancel();
    // Do not dispose the global player, let the provider handle it or keep it alive for background playback
    super.dispose();
  }



  void _showGestureOverlay() {
    setState(() => _showOverlay = true);
    _hideOverlayTimer?.cancel();
    _hideOverlayTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _showOverlay = false);
    });
  }

  String _gestureLabel() {
    switch (_currentGesture) {
      case _GestureType.brightness:
        return 'Độ sáng: ${(_gestureValue * 100).round()}%';
      case _GestureType.volume:
        return 'Âm lượng: ${(_gestureValue * 100).round()}%';
      case _GestureType.seek:
        final total = _player.state.duration;
        final pos = Duration(milliseconds: (_gestureValue * total.inMilliseconds).round());
        final sign = _gestureValue > 0 ? '+' : '';
        return '$sign${pos.inMinutes}:${(pos.inSeconds % 60).toString().padLeft(2, '0')}';
      default:
        return '';
    }
  }

  IconData _gestureIcon() {
    switch (_currentGesture) {
      case _GestureType.brightness:
        return Icons.brightness_6;
      case _GestureType.volume:
        return _gestureValue > 0 ? Icons.volume_up : Icons.volume_down;
      case _GestureType.seek:
        return _gestureValue > 0 ? Icons.fast_forward : Icons.fast_rewind;
      default:
        return Icons.touch_app;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: _toggleControls,
        onHorizontalDragStart: (details) {
          _initialPosition = _player.state.position;
          _gestureStartX = details.localPosition.dx;
          _currentGesture = _GestureType.seek;
          _isDragging = true;
          _showGestureOverlay();
        },
        onHorizontalDragUpdate: (details) {
          if (!_isDragging) return;
          final screenWidth = context.size?.width ?? 1;
          final delta = (details.localPosition.dx - _gestureStartX) / screenWidth;
          final totalMs = _player.state.duration.inMilliseconds;
          final seekMs = (_initialPosition.inMilliseconds + (delta * totalMs)).clamp(0, totalMs);
          _gestureValue = seekMs / (totalMs > 0 ? totalMs : 1);
          setState(() {});
          _player.seek(Duration(milliseconds: seekMs.round()));
        },
        onVerticalDragStart: (details) async {
          final screenWidth = context.size?.width ?? 1;
          _initialBrightness = await ScreenBrightness().current;
          _initialVolume = _currentVolume;
          _gestureStartX = details.localPosition.dx;
          _currentGesture = details.localPosition.dx < screenWidth / 2
              ? _GestureType.brightness
              : _GestureType.volume;
          _isDragging = true;
          _showGestureOverlay();
        },
        onVerticalDragUpdate: (details) async {
          if (!_isDragging) return;
          final screenHeight = context.size?.height ?? 1;
          final delta = -details.delta.dy / screenHeight;

          if (_currentGesture == _GestureType.brightness) {
            final newBrightness = (_initialBrightness + delta).clamp(0.0, 1.0);
            _gestureValue = newBrightness;
            await ScreenBrightness().setScreenBrightness(newBrightness);
          } else if (_currentGesture == _GestureType.volume) {
            final newVolume = (_initialVolume + delta).clamp(0.0, 1.0);
            _gestureValue = newVolume;
            try {
              VolumeController().setVolume(newVolume, showSystemUI: false);
            } catch (e, st) { debugPrint('Swallowed error in ${e.runtimeType}: $e\n$st'); }
          }
          setState(() {});
        },
        onHorizontalDragEnd: (_) {
          _isDragging = false;
          _currentGesture = _GestureType.none;
        },
        onVerticalDragEnd: (_) {
          _isDragging = false;
          _currentGesture = _GestureType.none;
        },
        child: Stack(
          children: [
            Video(
              controller: _controller,
              controls: NoVideoControls,
            ),

            // Custom Figma Controls Overlay
            AnimatedOpacity(
              opacity: _showControls ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 300),
              child: IgnorePointer(
                ignoring: !_showControls,
                child: Container(
                  color: Colors.black.withValues(alpha: 0.4),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Top Bar
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                            ),
                          ),
                          Row(
                            children: [
                              if (_pipSupported)
                                GestureDetector(
                                  onTap: _enterPip,
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    margin: const EdgeInsets.only(right: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(Icons.picture_in_picture_alt, color: Colors.white, size: 20),
                                  ),
                                ),
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.more_vert, color: Colors.white, size: 20),
                              ),
                            ],
                          ),
                        ],
                      ),
                      
                      // Center Play/Pause Huge Button
                      StreamBuilder<bool>(
                        stream: _player.stream.playing,
                        builder: (context, snapshot) {
                          final isPlaying = snapshot.data ?? true;
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (widget.playlistPaths != null)
                                IconButton(
                                  icon: const Icon(Icons.skip_previous, color: Colors.white, size: 32),
                                  onPressed: () {
                                    _player.previous();
                                    _startHideControlsTimer();
                                  },
                                ),
                              if (widget.playlistPaths != null)
                                const SizedBox(width: 24),
                              GestureDetector(
                                onTap: () {
                                  _player.playOrPause();
                                  _startHideControlsTimer();
                                },
                                child: Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    isPlaying ? Icons.pause : Icons.play_arrow,
                                    color: Colors.white,
                                    size: 40,
                                  ),
                                ),
                              ),
                              if (widget.playlistPaths != null)
                                const SizedBox(width: 24),
                              if (widget.playlistPaths != null)
                                IconButton(
                                  icon: const Icon(Icons.skip_next, color: Colors.white, size: 32),
                                  onPressed: () {
                                    _player.next();
                                    _startHideControlsTimer();
                                  },
                                ),
                            ],
                          );
                        },
                      ),
                      
                      // Bottom Progress Bar
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          StreamBuilder<Duration>(
                            stream: _player.stream.position,
                            builder: (context, posSnapshot) {
                              return StreamBuilder<Duration>(
                                stream: _player.stream.duration,
                                builder: (context, durSnapshot) {
                                  final position = posSnapshot.data ?? Duration.zero;
                                  final duration = durSnapshot.data ?? Duration.zero;
                                  final posText = '${position.inMinutes}:${(position.inSeconds % 60).toString().padLeft(2, '0')}';
                                  final durText = '${duration.inMinutes}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}';
                                  
                                  return Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(posText, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
                                      Text(durText, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
                                    ],
                                  );
                                },
                              );
                            },
                          ),
                          const SizedBox(height: 8),
                          StreamBuilder<Duration>(
                            stream: _player.stream.position,
                            builder: (context, posSnapshot) {
                              return StreamBuilder<Duration>(
                                stream: _player.stream.duration,
                                builder: (context, durSnapshot) {
                                  final position = posSnapshot.data ?? Duration.zero;
                                  final duration = durSnapshot.data ?? const Duration(seconds: 1);
                                  var progress = position.inMilliseconds / duration.inMilliseconds;
                                  if (progress.isNaN || progress.isInfinite) progress = 0;
                                  
                                  return LayoutBuilder(
                                    builder: (context, constraints) {
                                      return GestureDetector(
                                        onHorizontalDragUpdate: (details) {
                                          _startHideControlsTimer();
                                          var perc = details.localPosition.dx / constraints.maxWidth;
                                          perc = perc.clamp(0.0, 1.0);
                                          final newPos = duration.inMilliseconds * perc;
                                          _player.seek(Duration(milliseconds: newPos.round()));
                                        },
                                        onTapDown: (details) {
                                          _startHideControlsTimer();
                                          var perc = details.localPosition.dx / constraints.maxWidth;
                                          perc = perc.clamp(0.0, 1.0);
                                          final newPos = duration.inMilliseconds * perc;
                                          _player.seek(Duration(milliseconds: newPos.round()));
                                        },
                                        child: Container(
                                          height: 24, // Touch target height
                                          color: Colors.transparent,
                                          alignment: Alignment.center,
                                          child: Stack(
                                            alignment: Alignment.centerLeft,
                                            children: [
                                              Container(
                                                height: 6,
                                                width: double.infinity,
                                                decoration: BoxDecoration(
                                                  color: Colors.white.withValues(alpha: 0.2),
                                                  borderRadius: BorderRadius.circular(3),
                                                ),
                                              ),
                                              Container(
                                                height: 6,
                                                width: constraints.maxWidth * progress,
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFF3956D8),
                                                  borderRadius: BorderRadius.circular(3),
                                                ),
                                              ),
                                              Positioned(
                                                left: (constraints.maxWidth * progress) - 8,
                                                child: Container(
                                                  width: 16,
                                                  height: 16,
                                                  decoration: const BoxDecoration(
                                                    color: Colors.white,
                                                    shape: BoxShape.circle,
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: Colors.black26,
                                                        blurRadius: 4,
                                                        offset: Offset(0, 2),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    }
                                  );
                                },
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Gesture overlay indicator (Brightness/Volume/Seek)
            if (_showOverlay && _isDragging)
              Positioned.fill(
                child: IgnorePointer(
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: 0.3),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_gestureIcon(), color: Colors.white, size: 48),
                          const SizedBox(height: 12),
                          Text(
                            _gestureLabel(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (_currentGesture == _GestureType.brightness ||
                              _currentGesture == _GestureType.volume)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: SizedBox(
                                width: 160,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: _gestureValue.clamp(0, 1),
                                    backgroundColor: Colors.white24,
                                    color: _currentGesture == _GestureType.brightness
                                        ? const Color(0xFF3956D8)
                                        : const Color(0xFFFF3B30),
                                    minHeight: 6,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  double get _currentVolume {
    return _initialVolume;
  }
}

enum _GestureType { none, brightness, volume, seek }
