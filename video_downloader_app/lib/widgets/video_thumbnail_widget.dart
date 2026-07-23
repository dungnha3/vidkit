import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_downloader_app/services/thumbnail_service.dart';

class VideoThumbnailWidget extends StatefulWidget {
  final String videoPath;
  final bool isAudio;
  final double width;
  final double height;
  final double borderRadius;

  const VideoThumbnailWidget({
    super.key,
    required this.videoPath,
    this.isAudio = false,
    this.width = 48,
    this.height = 48,
    this.borderRadius = 12,
  });

  @override
  State<VideoThumbnailWidget> createState() => _VideoThumbnailWidgetState();
}

class _VideoThumbnailWidgetState extends State<VideoThumbnailWidget> {
  String? _thumbnailPath;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadThumbnail();
  }

  @override
  void didUpdateWidget(covariant VideoThumbnailWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoPath != widget.videoPath) {
      _loadThumbnail();
    }
  }

  Future<void> _loadThumbnail() async {
    if (widget.isAudio) {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
      return;
    }

    try {
      final thumbPath = await ThumbnailService.getThumbnailPath(widget.videoPath);
      final file = File(thumbPath);
      
      if (await file.exists()) {
        if (mounted) {
          setState(() {
            _thumbnailPath = thumbPath;
            _loading = false;
          });
        }
      } else {
        // Run generation in background
        await ThumbnailService.generateThumbnail(widget.videoPath);
        if (await file.exists()) {
          if (mounted) {
            setState(() {
              _thumbnailPath = thumbPath;
              _loading = false;
            });
          }
        } else {
          if (mounted) setState(() => _loading = false);
        }
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isAudio) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: Colors.orange.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(widget.borderRadius),
        ),
        child: const Icon(Icons.music_note, color: Colors.orange),
      );
    }

    if (_loading || _thumbnailPath == null) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: Colors.blue.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(widget.borderRadius),
        ),
        child: const Icon(Icons.movie_creation_outlined, color: Colors.blue),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: Image.file(
        File(_thumbnailPath!),
        width: widget.width,
        height: widget.height,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            width: widget.width,
            height: widget.height,
            color: Colors.blue.withValues(alpha: 0.2),
            child: const Icon(Icons.movie_creation_outlined, color: Colors.blue),
          );
        },
      ),
    );
  }
}
