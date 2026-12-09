import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:volume_controller/volume_controller.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/features/player/player_gesture_math.dart';
import 'package:video_downloader_app/features/player/playlist_media_resolver.dart';
import 'package:video_downloader_app/features/player/providers/player_provider.dart';
import 'package:video_downloader_app/features/security/services/vault_access_controller.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/media_file_type.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

class PlayerScreen extends ConsumerStatefulWidget {
  const PlayerScreen({
    super.key,
    this.filePath,
    this.playlistPaths,
    this.initialIndex = 0,
    this.title = 'Player',
    this.httpHeaders,
    this.videoSurface,
    this.isSensitive = false,
    @visibleForTesting this.pipSupportedOverride,
  }) : assert(filePath != null || playlistPaths != null);

  final String? filePath;
  final List<String>? playlistPaths;
  final int initialIndex;
  final String title;
  final Map<String, String>? httpHeaders;
  @visibleForTesting
  final Widget? videoSurface;
  final bool isSensitive;
  @visibleForTesting
  final bool? pipSupportedOverride;

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen>
    with WidgetsBindingObserver {
  late Player _player;
  VideoController? _controller;
  static const _pipChannel = MethodChannel(
    'com.nltdstudio.vidkit/pip',
  );

  // Gesture state
  double _initialBrightness = 0.5;
  double _initialVolume = 0.5;
  Duration _initialPosition = Duration.zero;
  bool _isDragging = false;
  _GestureType _currentGesture = _GestureType.none;
  double _gestureValue = 0;
  double _gestureStartX = 0;
  double _gestureStartY = 0;
  Duration _gestureSeekOffset = Duration.zero;
  Timer? _hideOverlayTimer;

  StreamSubscription<bool>? _bufferingSubscription;
  StreamSubscription<String>? _errorSubscription;
  StreamSubscription<Playlist>? _playlistSubscription;
  StreamSubscription<VideoParams>? _videoParamsSubscription;
  bool _isBuffering = false;
  String? _playbackError;
  bool _missingMedia = false;
  List<String> _resolvedPlaylistPaths = const [];
  int _resolvedInitialIndex = 0;
  int _currentPlaylistIndex = 0;
  String? _currentTrackName;

  bool get _hasPlaylist => widget.playlistPaths != null;

  bool get _canPrevious => _hasPlaylist && _currentPlaylistIndex > 0;

  bool get _canNext =>
      _hasPlaylist &&
      _currentPlaylistIndex >= 0 &&
      _currentPlaylistIndex + 1 < _resolvedPlaylistPaths.length;

  // Overlay visibility
  bool _showControls = true;
  Timer? _hideControlsTimer;
  bool _showOverlay = false;

  // PiP support
  bool _pipSupported = false;
  bool _videoTrackDetected = false;

  bool get _isVisualMedia {
    final currentPath = _hasPlaylist && _resolvedPlaylistPaths.isNotEmpty
        ? _resolvedPlaylistPaths[_currentPlaylistIndex.clamp(
            0,
            _resolvedPlaylistPaths.length - 1,
          )]
        : widget.filePath;
    if (currentPath == null) return _videoTrackDetected;
    final type = MediaFileClassifier.classifyPath(currentPath);
    return type == MediaFileType.video ||
        (type == MediaFileType.unsupported && _videoTrackDetected);
  }

  bool get _isSensitiveMedia =>
      widget.isSensitive ||
      (widget.filePath != null &&
          (widget.filePath!.contains('vault_plain_') ||
              widget.filePath!.contains('.vault_')));

  int _openOperationToken = 0;
  int? _pendingOpenToken;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _player = ref.read(playerProvider);
    if (widget.videoSurface == null) {
      _controller = VideoController(_player);
    }
    _isBuffering = _player.state.buffering;
    _bufferingSubscription = _player.stream.buffering.listen((isBuffering) {
      if (!mounted) return;
      setState(() => _isBuffering = isBuffering);
    });
    _errorSubscription = _player.stream.error.listen((error) {
      if (!mounted || error.trim().isEmpty) return;
      setState(() {
        _playbackError = error;
        _isBuffering = false;
      });
    });
    _resolvedPlaylistPaths = widget.playlistPaths ?? const [];
    _currentPlaylistIndex = widget.initialIndex.clamp(
      0,
      _resolvedPlaylistPaths.isEmpty ? 0 : _resolvedPlaylistPaths.length - 1,
    );
    if (_resolvedPlaylistPaths.isNotEmpty) {
      _currentTrackName = _mediaDisplayName(
        _resolvedPlaylistPaths[_currentPlaylistIndex],
      );
    }
    _playlistSubscription = _player.stream.playlist.listen(
      _handlePlaylistChanged,
    );
    _videoParamsSubscription = _player.stream.videoParams.listen((params) {
      if (!mounted) return;
      final detected = (params.w ?? 0) > 0 && (params.h ?? 0) > 0;
      if (detected != _videoTrackDetected) {
        setState(() => _videoTrackDetected = detected);
      }
    });
    unawaited(_openCurrentMedia());
    _initVolume();
    if (widget.pipSupportedOverride != null) {
      _pipSupported = widget.pipSupportedOverride!;
    } else {
      _checkPipSupport();
    }
    _startHideControlsTimer();
    if (_isSensitiveMedia) {
      VaultAccessController.instance.addListener(_handleVaultAccessChanged);
    }
  }

  void _handleVaultAccessChanged() {
    if (_isSensitiveMedia && !VaultAccessController.instance.isUnlocked) {
      _openOperationToken++;
      _player.stop();
      if (mounted) {
        Navigator.of(context).maybePop();
      }
    }
  }

  void _handlePlaylistChanged(Playlist playlist) {
    if (!mounted) return;
    final paths = playlist.medias.map((media) => media.uri).toList();
    // media_kit can publish an empty playlist while an initial open is still
    // pending. Keep the route's requested projection for that transient state,
    // but invalidate it once no open owns the player anymore.
    if (paths.isEmpty) {
      if (_pendingOpenToken != null) return;
      setState(() {
        _resolvedPlaylistPaths = const [];
        _currentPlaylistIndex = 0;
        _currentTrackName = null;
        _videoTrackDetected = false;
      });
      return;
    }
    final index = playlist.index.clamp(0, paths.length - 1);
    setState(() {
      _resolvedPlaylistPaths = paths;
      _currentPlaylistIndex = index;
      _currentTrackName = paths.isEmpty
          ? null
          : _mediaDisplayName(paths[index]);
      _videoTrackDetected = false;
    });
  }

  String _mediaDisplayName(String path) {
    final rawName = path.split(RegExp(r'[/\\]')).last;
    try {
      return Uri.decodeComponent(rawName);
    } catch (_) {
      return rawName;
    }
  }

  void _cancelPendingOpen() {
    if (_pendingOpenToken == null) return;
    _pendingOpenToken = null;
    _openOperationToken++;
    if (_isSensitiveMedia) {
      unawaited(_player.stop());
    }
  }

  Future<void> _openCurrentMedia() async {
    final int operationToken = ++_openOperationToken;
    _pendingOpenToken = operationToken;
    if (mounted) {
      setState(() {
        _playbackError = null;
        _missingMedia = false;
        _isBuffering = true;
      });
    }
    try {
      final requestedPaths = _resolvedPlaylistPaths.isNotEmpty
          ? _resolvedPlaylistPaths
          : widget.playlistPaths;
      if (requestedPaths != null && requestedPaths.isNotEmpty) {
        final resolution = await resolvePlaylistMedia(
          requestedPaths,
          selectedIndex: _currentPlaylistIndex,
        );
        if (operationToken != _openOperationToken || !mounted) return;
        if (resolution.playablePaths.isEmpty) {
          _pendingOpenToken = null;
          setState(() {
            _missingMedia = true;
            _isBuffering = false;
          });
          return;
        }
        _resolvedPlaylistPaths = resolution.playablePaths;
        _resolvedInitialIndex = resolution.selectedIndex ?? 0;
        _resolvedPlaylistPaths = resolution.playablePaths;
        _currentPlaylistIndex = _resolvedInitialIndex;
        _currentTrackName = _mediaDisplayName(
          _resolvedPlaylistPaths[_currentPlaylistIndex],
        );
        final medias = _resolvedPlaylistPaths
            .map((path) => Media(path, httpHeaders: widget.httpHeaders))
            .toList();
        await _player.open(
          Playlist(medias, index: _resolvedInitialIndex),
          play: false,
        );
      } else if (widget.filePath != null) {
        await _player.open(
          Media(widget.filePath!, httpHeaders: widget.httpHeaders),
          play: false,
        );
      }

      // Check cancellation and mounted state after open() completes
      if (operationToken != _openOperationToken || !mounted) {
        if (_isSensitiveMedia) {
          await _player.stop();
        }
        return;
      }

      if (_pendingOpenToken != operationToken) return;
      _pendingOpenToken = null;

      // If media is sensitive Vault content, enforce security boundary:
      // must be resumed and Vault must be actively unlocked.
      if (_isSensitiveMedia) {
        final lifecycleState = WidgetsBinding.instance.lifecycleState;
        final isResumed =
            lifecycleState == null ||
            lifecycleState == AppLifecycleState.resumed;
        final isUnlocked = VaultAccessController.instance.isUnlocked;
        if (!isResumed || !isUnlocked || !mounted) {
          await _player.stop();
          return;
        }
      }

      await _player.play();
    } catch (error) {
      if (operationToken != _openOperationToken || !mounted) return;
      if (_pendingOpenToken == operationToken) _pendingOpenToken = null;
      setState(() {
        _playbackError = error.toString();
        _isBuffering = false;
      });
    }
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
      final supported =
          await _pipChannel.invokeMethod('isPipSupported') as bool? ?? false;
      if (mounted) setState(() => _pipSupported = supported);
    } catch (_) {
      if (mounted) setState(() => _pipSupported = false);
    }
  }

  Future<void> _enterPip() async {
    if (!_pipSupported || _isSensitiveMedia || !_isVisualMedia) return;
    final l10n = AppLocalizations.of(context)!;
    try {
      final entered =
          await _pipChannel.invokeMethod<bool>('enterPip', {
            'width': 16,
            'height': 9,
          }) ??
          false;
      if (!entered && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.playerPictureInPictureFailed)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.playerPictureInPictureFailed)),
        );
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_isSensitiveMedia && state != AppLifecycleState.resumed) {
      // Sensitive Vault media must never play in background or when inactive
      _openOperationToken++;
      _player.stop();
      return;
    }
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      // Keep player active for background audio — no action needed,
      // media_kit continues playback natively
    }
  }

  @override
  void dispose() {
    _cancelPendingOpen();
    _openOperationToken++;
    if (_isSensitiveMedia) {
      VaultAccessController.instance.removeListener(_handleVaultAccessChanged);
      _player.stop();
    }
    WidgetsBinding.instance.removeObserver(this);
    _hideOverlayTimer?.cancel();
    _hideControlsTimer?.cancel();
    unawaited(_bufferingSubscription?.cancel());
    unawaited(_errorSubscription?.cancel());
    unawaited(_playlistSubscription?.cancel());
    unawaited(_videoParamsSubscription?.cancel());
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
    final l10n = AppLocalizations.of(context)!;
    switch (_currentGesture) {
      case _GestureType.brightness:
        return l10n.playerBrightness((_gestureValue * 100).round());
      case _GestureType.volume:
        return l10n.playerVolume((_gestureValue * 100).round());
      case _GestureType.seek:
        final absoluteSeconds = _gestureSeekOffset.inSeconds.abs();
        final minutes = absoluteSeconds ~/ 60;
        final seconds = (absoluteSeconds % 60).toString().padLeft(2, '0');
        final sign = _gestureSeekOffset.isNegative ? '-' : '+';
        return '$sign$minutes:$seconds';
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
        return _gestureSeekOffset.isNegative
            ? Icons.fast_rewind
            : Icons.fast_forward;
      default:
        return Icons.touch_app;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: _toggleControls,
        onHorizontalDragStart: (details) {
          _initialPosition = _player.state.position;
          _gestureStartX = details.localPosition.dx;
          _gestureSeekOffset = Duration.zero;
          _currentGesture = _GestureType.seek;
          _isDragging = true;
          _showGestureOverlay();
        },
        onHorizontalDragUpdate: (details) {
          if (!_isDragging) return;
          final screenWidth = context.size?.width ?? 1;
          final result = horizontalSeekResult(
            initialPosition: _initialPosition,
            duration: _player.state.duration,
            startX: _gestureStartX,
            currentX: details.localPosition.dx,
            width: screenWidth,
          );
          _gestureSeekOffset = result.offset;
          setState(() {});
          _player.seek(result.target);
        },
        onVerticalDragStart: (details) async {
          final screenWidth = context.size?.width ?? 1;
          _initialBrightness = await ScreenBrightness().current;
          try {
            _initialVolume = await VolumeController().getVolume();
          } catch (_) {
            // Keep the last known volume if the platform cannot read it.
          }
          _gestureStartX = details.localPosition.dx;
          _gestureStartY = details.localPosition.dy;
          _currentGesture = details.localPosition.dx < screenWidth / 2
              ? _GestureType.brightness
              : _GestureType.volume;
          _isDragging = true;
          _showGestureOverlay();
        },
        onVerticalDragUpdate: (details) async {
          if (!_isDragging) return;
          final screenHeight = context.size?.height ?? 1;

          if (_currentGesture == _GestureType.brightness) {
            final newBrightness = verticalGestureValue(
              initialValue: _initialBrightness,
              startY: _gestureStartY,
              currentY: details.localPosition.dy,
              height: screenHeight,
            );
            _gestureValue = newBrightness;
            await ScreenBrightness().setScreenBrightness(newBrightness);
          } else if (_currentGesture == _GestureType.volume) {
            final newVolume = verticalGestureValue(
              initialValue: _initialVolume,
              startY: _gestureStartY,
              currentY: details.localPosition.dy,
              height: screenHeight,
            );
            _gestureValue = newVolume;
            try {
              VolumeController().setVolume(newVolume, showSystemUI: false);
            } catch (e, st) {
              debugPrint('Swallowed error in ${e.runtimeType}: $e\n$st');
            }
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
            widget.videoSurface ??
                Video(controller: _controller!, controls: null),

            // Custom Figma Controls Overlay
            AnimatedOpacity(
              key: const ValueKey('player-controls-overlay'),
              opacity: _showControls ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 150),
              child: IgnorePointer(
                ignoring: !_showControls,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.62),
                        Colors.black.withValues(alpha: 0.18),
                        Colors.black.withValues(alpha: 0.68),
                      ],
                      stops: const [0, 0.48, 1],
                    ),
                  ),
                  child: SafeArea(
                    minimum: const EdgeInsets.symmetric(
                      horizontal: UiSpacing.section,
                      vertical: UiSpacing.standard,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Top Bar
                        Row(
                          children: [
                            _PlayerIconButton(
                              tooltip: l10n.playerBack,
                              icon: Icons.arrow_back,
                              onPressed: () {
                                _cancelPendingOpen();
                                Navigator.pop(context);
                              },
                            ),
                            const SizedBox(width: UiSpacing.related),
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    widget.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: textTheme.titleSmall?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (_hasPlaylist && _currentTrackName != null)
                                    Text(
                                      l10n.playerTrackPosition(
                                        _currentPlaylistIndex + 1,
                                        _resolvedPlaylistPaths.length,
                                        _currentTrackName!,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: textTheme.labelSmall?.copyWith(
                                        color: Colors.white70,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: UiSpacing.related),
                            Row(
                              children: [
                                if (_pipSupported && _isVisualMedia)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      right: UiSpacing.compact,
                                    ),
                                    child: _PlayerIconButton(
                                      tooltip: l10n.playerPictureInPicture,
                                      icon: Icons.picture_in_picture_alt,
                                      onPressed: _enterPip,
                                    ),
                                  ),
                                _PlayerIconButton(
                                  tooltip: l10n.playerMoreOptions,
                                  icon: Icons.more_vert,
                                  onPressed: _showMoreOptions,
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
                                if (_hasPlaylist)
                                  IconButton(
                                    tooltip: l10n.playerPrevious,
                                    icon: const Icon(
                                      Icons.skip_previous,
                                      color: Colors.white,
                                      size: 32,
                                    ),
                                    onPressed: _canPrevious
                                        ? () {
                                            _player.previous();
                                            _startHideControlsTimer();
                                          }
                                        : null,
                                  ),
                                if (_hasPlaylist)
                                  const SizedBox(width: UiSpacing.section),
                                IconButton(
                                  key: const ValueKey('player-play-button'),
                                  tooltip: isPlaying
                                      ? l10n.actionPause
                                      : l10n.actionPlay,
                                  onPressed: () {
                                    _player.playOrPause();
                                    _startHideControlsTimer();
                                  },
                                  icon: Icon(
                                    isPlaying ? Icons.pause : Icons.play_arrow,
                                  ),
                                  iconSize: 40,
                                  color: Colors.white,
                                  style: IconButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: VidKitColors.primary,
                                    fixedSize: const Size.square(80),
                                  ),
                                ),
                                if (_hasPlaylist)
                                  const SizedBox(width: UiSpacing.section),
                                if (_hasPlaylist)
                                  IconButton(
                                    tooltip: l10n.playerNext,
                                    icon: const Icon(
                                      Icons.skip_next,
                                      color: Colors.white,
                                      size: 32,
                                    ),
                                    onPressed: _canNext
                                        ? () {
                                            _player.next();
                                            _startHideControlsTimer();
                                          }
                                        : null,
                                  ),
                              ],
                            );
                          },
                        ),

                        // Bottom Progress Bar
                        Container(
                          key: const ValueKey('player-progress-panel'),
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.56),
                            borderRadius: BorderRadius.circular(
                              UiRadius.overlay,
                            ),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.12),
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              StreamBuilder<Duration>(
                                stream: _player.stream.position,
                                builder: (context, posSnapshot) {
                                  return StreamBuilder<Duration>(
                                    stream: _player.stream.duration,
                                    builder: (context, durSnapshot) {
                                      final position =
                                          posSnapshot.data ?? Duration.zero;
                                      final duration =
                                          durSnapshot.data ?? Duration.zero;
                                      final posText =
                                          '${position.inMinutes}:${(position.inSeconds % 60).toString().padLeft(2, '0')}';
                                      final durText =
                                          '${duration.inMinutes}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}';

                                      return Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            posText,
                                            style: textTheme.labelMedium
                                                ?.copyWith(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                          ),
                                          Text(
                                            durText,
                                            style: textTheme.labelMedium
                                                ?.copyWith(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                          ),
                                        ],
                                      );
                                    },
                                  );
                                },
                              ),
                              const SizedBox(height: UiSpacing.compact),
                              StreamBuilder<Duration>(
                                stream: _player.stream.position,
                                builder: (context, posSnapshot) {
                                  return StreamBuilder<Duration>(
                                    stream: _player.stream.duration,
                                    builder: (context, durSnapshot) {
                                      final position =
                                          posSnapshot.data ?? Duration.zero;
                                      final duration =
                                          durSnapshot.data ??
                                          const Duration(seconds: 1);
                                      var progress =
                                          position.inMilliseconds /
                                          duration.inMilliseconds;
                                      if (progress.isNaN || progress.isInfinite) {
                                        progress = 0;
                                      }

                                      final maxMilliseconds =
                                          duration.inMilliseconds > 0
                                          ? duration.inMilliseconds
                                          : 1;
                                      final sliderValue = position
                                          .inMilliseconds
                                          .clamp(0, maxMilliseconds)
                                          .toDouble();

                                      return Semantics(
                                        container: true,
                                        label: l10n.playerPlaybackPosition,
                                        child: SliderTheme(
                                          data: SliderTheme.of(context).copyWith(
                                            trackHeight: 6,
                                            activeTrackColor:
                                                VidKitColors.primary,
                                            inactiveTrackColor: Colors.white
                                                .withValues(alpha: 0.2),
                                            thumbColor: Colors.white,
                                            overlayColor: Colors.white
                                                .withValues(alpha: 0.12),
                                            thumbShape:
                                                const RoundSliderThumbShape(
                                                  enabledThumbRadius: 8,
                                                ),
                                            overlayShape:
                                                const RoundSliderOverlayShape(
                                                  overlayRadius: 20,
                                                ),
                                          ),
                                          child: Slider(
                                            value: sliderValue,
                                            max: maxMilliseconds.toDouble(),
                                            onChangeStart: (_) =>
                                                _startHideControlsTimer(),
                                            onChanged:
                                                duration.inMilliseconds <= 0
                                                ? null
                                                : (value) {
                                                    _startHideControlsTimer();
                                                    _player.seek(
                                                      Duration(
                                                        milliseconds: value
                                                            .round(),
                                                      ),
                                                    );
                                                  },
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            if (_missingMedia)
              _PlayerStatusOverlay(
                icon: Icons.error_outline,
                title: l10n.playerMissingMediaTitle,
                description: l10n.playerMissingMediaDescription,
                actionLabel: l10n.playerReturnToPlaylist,
                onAction: () => Navigator.of(context).maybePop(),
              )
            else if (_playbackError != null)
              _PlayerStatusOverlay(
                icon: Icons.error_outline,
                title: l10n.playerErrorTitle,
                description: l10n.playerErrorDescription,
                actionLabel: l10n.playerRetry,
                onAction: _openCurrentMedia,
              )
            else if (_isBuffering)
              _PlayerStatusOverlay(
                title: l10n.playerLoading,
                showProgress: true,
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
                          const SizedBox(height: UiSpacing.related),
                          Text(
                            _gestureLabel(),
                            style: textTheme.titleMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (_currentGesture == _GestureType.brightness ||
                              _currentGesture == _GestureType.volume)
                            Padding(
                              padding: const EdgeInsets.only(
                                top: UiSpacing.compact,
                              ),
                              child: SizedBox(
                                width: 160,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: _gestureValue.clamp(0, 1),
                                    backgroundColor: Colors.white24,
                                    color:
                                        _currentGesture ==
                                            _GestureType.brightness
                                        ? VidKitColors.primary
                                        : VidKitColors.error,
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

  Future<void> _showMoreOptions() async {
    _hideControlsTimer?.cancel();
    final selectedRate = await showModalBottomSheet<double>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final l10n = AppLocalizations.of(context)!;
        final currentRate = _player.state.rate;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              UiSpacing.standard,
              0,
              UiSpacing.standard,
              UiSpacing.standard,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.playerPlaybackSpeed,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: UiSpacing.compact),
                for (final rate in const [0.5, 1.0, 1.5, 2.0]) ...[
                  Card(
                    key: ValueKey('player-speed-$rate'),
                    elevation: 0,
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      minTileHeight: 52,
                      selected: rate == currentRate,
                      title: Text(
                        '${rate.toStringAsFixed(rate == 1.0 ? 0 : 1)}×',
                      ),
                      trailing: rate == currentRate
                          ? const Icon(Icons.check_rounded)
                          : null,
                      onTap: () => Navigator.pop(context, rate),
                    ),
                  ),
                  const SizedBox(height: UiSpacing.compact),
                ],
              ],
            ),
          ),
        );
      },
    );
    if (selectedRate != null) {
      await _player.setRate(selectedRate);
    }
    if (mounted) _startHideControlsTimer();
  }
}

class _PlayerIconButton extends StatelessWidget {
  const _PlayerIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(UiRadius.card),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}

class _PlayerStatusOverlay extends StatelessWidget {
  const _PlayerStatusOverlay({
    required this.title,
    this.icon,
    this.description,
    this.actionLabel,
    this.onAction,
    this.showProgress = false,
  });

  final String title;
  final IconData? icon;
  final String? description;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool showProgress;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.7),
        child: Center(
          child: Semantics(
            liveRegion: true,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(UiSpacing.section),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showProgress)
                    const CircularProgressIndicator(color: Colors.white)
                  else if (icon != null)
                    Icon(icon, color: Colors.white, size: 48),
                  const SizedBox(height: UiSpacing.standard),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (description != null) ...[
                    const SizedBox(height: UiSpacing.compact),
                    Text(
                      description!,
                      textAlign: TextAlign.center,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: Colors.white70),
                    ),
                  ],
                  if (actionLabel != null && onAction != null) ...[
                    const SizedBox(height: UiSpacing.section),
                    FilledButton.icon(
                      onPressed: onAction,
                      icon: const Icon(Icons.refresh),
                      label: Text(actionLabel!),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _GestureType { none, brightness, volume, seek }
