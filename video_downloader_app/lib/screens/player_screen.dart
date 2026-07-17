import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:volume_controller/volume_controller.dart';
import '../services/subtitle_service.dart';

class PlayerScreen extends StatefulWidget {
  final String filePath;
  final String? subtitlePath;
  final String title;

  const PlayerScreen({
    super.key,
    required this.filePath,
    this.subtitlePath,
    this.title = 'Player',
  });

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> with WidgetsBindingObserver {
  late final Player _player;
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
  bool _showOverlay = false;

  // Subtitle state
  List<SubtitleEntry> _subtitles = [];
  String _currentSubtitle = '';
  Timer? _subtitleTimer;

  // PiP support
  bool _pipSupported = false;
  bool _isInPipMode = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _player = Player();
    _controller = VideoController(_player);
    _player.open(Media(widget.filePath));
    _initVolume();
    _loadSubtitles();
    _checkPipSupport();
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
    } catch (_) {}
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
    _subtitleTimer?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _loadSubtitles() async {
    List<SubtitleEntry> subs = [];
    if (widget.subtitlePath != null) {
      subs = await SubtitleService.parseFile(widget.subtitlePath!);
    }
    if (subs.isEmpty) {
      final base = widget.filePath.replaceAll(RegExp(r'\.[^/.]+$'), '');
      for (final ext in ['.srt', '.vtt']) {
        final srtFile = '$base$ext';
        subs = await SubtitleService.parseFile(srtFile);
        if (subs.isNotEmpty) break;
      }
    }
    if (subs.isNotEmpty) {
      setState(() => _subtitles = subs);
      _startSubtitleTimer();
    }
  }

  void _startSubtitleTimer() {
    _subtitleTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted || _subtitles.isEmpty) return;
      final pos = _player.state.position;
      final active = SubtitleService.getActiveEntry(_subtitles, pos);
      final text = active?.text ?? '';
      if (text != _currentSubtitle) {
        setState(() => _currentSubtitle = text);
      }
    });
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
        return 'Brightness: ${(_gestureValue * 100).round()}%';
      case _GestureType.volume:
        return 'Volume: ${(_gestureValue * 100).round()}%';
      case _GestureType.seek:
        final total = _player.state.duration;
        final pos = Duration(milliseconds: (_gestureValue * total.inMilliseconds).round());
        final sign = _gestureValue > 0 ? '+' : '';
        return '${sign}${pos.inMinutes}:${(pos.inSeconds % 60).toString().padLeft(2, '0')}';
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
      appBar: AppBar(
        title: Text(widget.title, overflow: TextOverflow.ellipsis),
        backgroundColor: Colors.black,
        actions: [
          if (_pipSupported)
            IconButton(
              icon: const Icon(Icons.picture_in_picture_alt),
              tooltip: 'Picture-in-Picture',
              onPressed: _enterPip,
            ),
        ],
      ),
      body: GestureDetector(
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
            } catch (_) {}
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
              controls: MaterialVideoControls,
              fill: Colors.black,
            ),
            // Subtitle overlay
            if (_currentSubtitle.isNotEmpty)
              Positioned(
                left: 24,
                right: 24,
                bottom: 48,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _currentSubtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      shadows: [
                        Shadow(color: Colors.black87, blurRadius: 4),
                      ],
                    ),
                  ),
                ),
              ),
            // Gesture overlay indicator
            if (_showOverlay && _isDragging)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    color: Colors.black.withAlpha(100),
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
                                        ? const Color(0xFF06B6D4)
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
