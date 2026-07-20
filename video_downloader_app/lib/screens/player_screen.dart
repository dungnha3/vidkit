import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:volume_controller/volume_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import '../services/subtitle_service.dart';
import '../services/error_handler.dart';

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
  Duration _subtitleDelay = Duration.zero;
  String? _customSubtitlePath;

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
    final prefs = await SharedPreferences.getInstance();
    final savedPath = prefs.getString('sub_path_of_${widget.filePath}');
    final savedDelayMs = prefs.getInt('sub_delay_of_${widget.filePath}') ?? 0;
    _subtitleDelay = Duration(milliseconds: savedDelayMs);
    
    List<SubtitleEntry> subs = [];
    String? pathToLoad = savedPath ?? widget.subtitlePath;
    
    if (pathToLoad != null) {
      if (await File(pathToLoad).exists()) {
        subs = await SubtitleService.parseFile(pathToLoad);
        _customSubtitlePath = pathToLoad;
      }
    }
    
    if (subs.isEmpty) {
      // Auto detect
      final base = widget.filePath.replaceAll(RegExp(r'\.[^/.]+$'), '');
      for (final ext in ['.srt', '.vtt']) {
        final srtFile = '$base$ext';
        if (await File(srtFile).exists()) {
          subs = await SubtitleService.parseFile(srtFile);
          if (subs.isNotEmpty) {
            _customSubtitlePath = srtFile;
            break;
          }
        }
      }
    }
    
    if (mounted) {
      setState(() => _subtitles = subs);
      _startSubtitleTimer();
    }
  }

  void _startSubtitleTimer() {
    _subtitleTimer?.cancel();
    _subtitleTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted || _subtitles.isEmpty) return;
      final pos = _player.state.position + _subtitleDelay;
      final active = SubtitleService.getActiveEntry(_subtitles, pos);
      final text = active?.text ?? '';
      if (text != _currentSubtitle) {
        setState(() => _currentSubtitle = text);
      }
    });
  }



  List<SubtitleEntry> _getMockSubtitles(String lang) {
    return [
      SubtitleEntry(
        start: const Duration(seconds: 1),
        end: const Duration(seconds: 5),
        text: lang == 'en'
            ? '[English] Welcome to the Player!'
            : '[Tiếng Việt] Chào mừng bạn đến với trình phát!',
      ),
      SubtitleEntry(
        start: const Duration(seconds: 6),
        end: const Duration(seconds: 12),
        text: lang == 'en'
            ? 'This is a premium subtitle track synchronization.'
            : 'Đây là bản đồng bộ hóa phụ đề cao cấp.',
      ),
      SubtitleEntry(
        start: const Duration(seconds: 13),
        end: const Duration(seconds: 25),
        text: lang == 'en'
            ? 'You can adjust delay values dynamically.'
            : 'Bạn có thể tùy chỉnh độ trễ phụ đề trực tiếp.',
      ),
    ];
  }

  void _showTimeSyncDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final delaySeconds = _subtitleDelay.inMilliseconds / 1000.0;
            final subName = _customSubtitlePath != null 
                ? _customSubtitlePath!.split('/').last 
                : (_subtitles.isNotEmpty ? 'Phụ đề đang bật' : 'Chưa bật phụ đề');

            return AlertDialog(
              backgroundColor: const Color(0xFF1E293B),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text(
                'Đồng bộ thời gian',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tên file: $subName',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFFA8B0BA), fontSize: 13),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Độ trễ:',
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline, color: Color(0xFFEF4444)),
                            onPressed: () {
                              if (delaySeconds > -5.0) {
                                setState(() {
                                  _subtitleDelay = _subtitleDelay - const Duration(milliseconds: 500);
                                });
                                setDialogState(() {});
                              }
                            },
                          ),
                          Text(
                            '${delaySeconds > 0 ? "+" : ""}${delaySeconds.toStringAsFixed(1)}s',
                            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline, color: Color(0xFF22C55E)),
                            onPressed: () {
                              if (delaySeconds < 5.0) {
                                setState(() {
                                  _subtitleDelay = _subtitleDelay + const Duration(milliseconds: 500);
                                });
                                setDialogState(() {});
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      icon: const Icon(Icons.replay, size: 16, color: Color(0xFF06B6D4)),
                      label: const Text('Reset delay', style: TextStyle(color: Color(0xFF06B6D4), fontSize: 12)),
                      onPressed: () {
                        setState(() {
                          _subtitleDelay = Duration.zero;
                        });
                        setDialogState(() {});
                      },
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Hủy', style: TextStyle(color: Color(0xFF6B7280))),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF06B6D4),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setInt('sub_delay_of_${widget.filePath}', _subtitleDelay.inMilliseconds);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Đã lưu cài đặt phụ đề cho video này!')),
                      );
                      Navigator.pop(context); // Close dialog
                    }
                  },
                  child: const Text('Lưu cho video này', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showSubtitleSettings() async {
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF151B2C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Cấu hình Phụ đề',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.language, color: Colors.white70),
                title: const Text('English', style: TextStyle(color: Colors.white, fontSize: 14)),
                trailing: _customSubtitlePath == 'en_mock'
                    ? const Icon(Icons.check, color: Color(0xFF22C55E))
                    : null,
                onTap: () {
                  setState(() {
                    _subtitles = _getMockSubtitles('en');
                    _customSubtitlePath = 'en_mock';
                  });
                  _startSubtitleTimer();
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.language, color: Colors.white70),
                title: const Text('Vietnamese', style: TextStyle(color: Colors.white, fontSize: 14)),
                trailing: _customSubtitlePath == 'vi_mock'
                    ? const Icon(Icons.check, color: Color(0xFF22C55E))
                    : null,
                onTap: () {
                  setState(() {
                    _subtitles = _getMockSubtitles('vi');
                    _customSubtitlePath = 'vi_mock';
                  });
                  _startSubtitleTimer();
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.file_open, color: Color(0xFF06B6D4)),
                title: const Text(
                  'Nhập phụ đề từ thiết bị',
                  style: TextStyle(color: Color(0xFF06B6D4), fontWeight: FontWeight.bold, fontSize: 14),
                ),
                onTap: () async {
                  try {
                    final result = await FilePicker.platform.pickFiles(
                      type: FileType.custom,
                      allowedExtensions: ['srt', 'vtt'],
                    );
                    if (result != null && result.files.single.path != null) {
                      final filePath = result.files.single.path!;
                      final filename = result.files.single.name;
                      final parsed = await SubtitleService.parseFile(filePath);
                      if (parsed.isEmpty) {
                        throw Exception('File rỗng hoặc sai định dạng.');
                      }
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setString('sub_path_of_${widget.filePath}', filePath);
                      setState(() {
                        _subtitles = parsed;
                        _customSubtitlePath = filePath;
                      });
                      _startSubtitleTimer();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Đã nhập phụ đề thành công: $filename')),
                        );
                        Navigator.pop(context);
                      }
                    }
                  } catch (e) {
                    if (context.mounted) {
                      Navigator.pop(context); // Close bottom sheet first
                      AppErrorHandler.instance.showError(
                        context,
                        error: 'Không đọc được định dạng phụ đề. Vui lòng chọn .srt hoặc .vtt hợp lệ.',
                        category: ErrorCategory.unsupported,
                      );
                    }
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.sync, color: Colors.white70),
                title: const Text('Đồng bộ thời gian', style: TextStyle(color: Colors.white, fontSize: 14)),
                onTap: () {
                  Navigator.pop(context);
                  _showTimeSyncDialog();
                },
              ),
              ListTile(
                leading: const Icon(Icons.subtitles_off, color: Colors.white70),
                title: const Text('Tắt phụ đề', style: TextStyle(color: Colors.white, fontSize: 14)),
                trailing: _subtitles.isEmpty
                    ? const Icon(Icons.check, color: Color(0xFF22C55E))
                    : null,
                onTap: () async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.remove('sub_path_of_${widget.filePath}');
                  setState(() {
                    _subtitles = [];
                    _currentSubtitle = '';
                    _customSubtitlePath = null;
                  });
                  if (context.mounted) Navigator.pop(context);
                },
              ),
            ],
          ),
        );
      },
    );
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
      appBar: AppBar(
        title: Text(widget.title, overflow: TextOverflow.ellipsis),
        backgroundColor: Colors.black,
        actions: [
          IconButton(
            icon: const Icon(Icons.subtitles, color: Colors.white),
            tooltip: 'Cài đặt Phụ đề',
            onPressed: _showSubtitleSettings,
          ),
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
