import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/models/extract_format.dart';
import 'package:video_downloader_app/services/legal_compliance_service.dart';
import 'package:video_downloader_app/services/battery_optimization_service.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/browser/providers/browser_providers.dart';
import 'package:video_downloader_app/features/player/player_screen.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/features/settings/subscription_screen.dart';

class QualityPickerSheet extends ConsumerStatefulWidget {
  final List<ExtractFormat> formats;
  final String? videoTitle;
  final String? thumbnailUrl;
  final Duration? duration;
  final String siteName;

  const QualityPickerSheet({
    super.key,
    required this.formats,
    this.videoTitle,
    this.thumbnailUrl,
    this.duration,
    required this.siteName,
  });

  @override
  ConsumerState<QualityPickerSheet> createState() => _QualityPickerSheetState();
}

class _QualityPickerSheetState extends ConsumerState<QualityPickerSheet>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late List<ExtractFormat> _videoFormats;
  late List<ExtractFormat> _audioFormats;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    _videoFormats = widget.formats.where((f) {
      final q = f.quality.toLowerCase();
      return !q.contains('audio') &&
          f.ext != 'm4a' &&
          f.ext != 'mp3' &&
          f.ext != 'opus';
    }).toList();

    // Always provide our own MP3 extraction options based on the best available format
    final bestSource = widget.formats.isNotEmpty ? widget.formats.first : null;
    if (bestSource != null) {
      _audioFormats = [
        ExtractFormat(
          url: bestSource.url,
          ext: 'mp3',
          quality: '128k',
          size: bestSource.size,
          replayHeaders: bestSource.replayHeaders,
        ),
        ExtractFormat(
          url: bestSource.url,
          ext: 'mp3',
          quality: '256k',
          size: bestSource.size,
          replayHeaders: bestSource.replayHeaders,
        ),
        ExtractFormat(
          url: bestSource.url,
          ext: 'mp3',
          quality: '320k',
          size: bestSource.size,
          replayHeaders: bestSource.replayHeaders,
        ),
      ];
    } else {
      _audioFormats = [];
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _startDownload(ExtractFormat fmt, bool isAudio) async {
    if (isAudio && (fmt.quality == '256k' || fmt.quality == '320k')) {
      final isPro = ref.read(subscriptionProvider).isPro;
      if (!isPro) {
        Navigator.of(context).pop();
        Navigator.of(context).push(
          MaterialPageRoute(builder: (context) => const SubscriptionScreen()),
        );
        return;
      }
    }

    Navigator.of(context).pop();

    final consentOk = await LegalComplianceService.instance
        .checkAndShowCopyrightConsent(context);
    if (!consentOk) return;

    BatteryOptimizationService.instance.showDialogIfNeeded(
      context,
      fileSizeMb: fmt.size,
    );

    final taskId = DateTime.now().millisecondsSinceEpoch.toString();
    ref
        .read(downloadsListProvider.notifier)
        .add(
          DownloadTask(
            id: taskId,
            url: fmt.url,
            title: widget.videoTitle != null && widget.videoTitle!.isNotEmpty
                ? widget.videoTitle!
                : 'Video từ ${widget.siteName}',
            isAudioOnly: isAudio,
            audioBitrate: isAudio ? fmt.quality : '128k',
          ),
        );

    if (mounted) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: isDark
              ? const Color(0xFF1E293B)
              : const Color(0xFFF3F4F6),
          content: Text(
            isAudio
                ? 'Đã bắt đầu tải Âm thanh (sẽ convert sang MP3)...'
                : 'Đã bắt đầu tải Video dưới nền!',
            style: TextStyle(color: Theme.of(context).colorScheme.primary),
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(12),
          action: SnackBarAction(
            label: 'XEM TIẾN TRÌNH',
            textColor: Theme.of(context).colorScheme.primary,
            onPressed: () {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              ref.read(tabIndexProvider.notifier).setIndex(1);
            },
          ),
        ),
      );
    }
  }

  void _playDirectly(ExtractFormat fmt) {
    Navigator.of(context).pop();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlayerScreen(
          filePath: fmt.url, // MediaKit supports network URL
          title: widget.videoTitle ?? 'Streaming Video',
          httpHeaders: fmt.replayHeaders,
        ),
      ),
    );
  }

  Widget _buildList(List<ExtractFormat> list, bool isAudio) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (list.isEmpty) {
      return Center(
        child: Text(
          'Không tìm thấy định dạng phù hợp',
          style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600]),
        ),
      );
    }
    return ListView.separated(
      itemCount: list.length,
      separatorBuilder: (_, __) => Divider(
        color: isDark ? Colors.grey[800] : Colors.grey[200],
        height: 1,
      ),
      itemBuilder: (ctx, idx) {
        final fmt = list[idx];
        final isProAudio =
            isAudio && (fmt.quality == '256k' || fmt.quality == '320k');
        String displayTitle;
        if (isAudio) {
          if (fmt.quality == '128k')
            displayTitle = 'Tiêu chuẩn (128kbps)';
          else if (fmt.quality == '256k')
            displayTitle = 'Chất lượng cao (256kbps)';
          else
            displayTitle = 'Phòng thu (320kbps)';
        } else {
          final resolution = _resolutionLabel(fmt.quality);
          final format = _formatLabel(fmt.ext);
          displayTitle = resolution == null
              ? format ?? 'Detected stream'
              : format == null
              ? resolution
              : '$resolution ($format)';
        }

        final details = <String>[
          if (!isAudio && _formatLabel(fmt.ext) != null)
            'Format: ${_formatLabel(fmt.ext)}',
          if (!isAudio && _resolutionLabel(fmt.quality) != null)
            'Resolution: ${_resolutionLabel(fmt.quality)}',
          if (fmt.size != null && fmt.size! > 0)
            'Estimated size: ${fmt.size} MB',
          isProAudio ? 'Requires Pro' : 'Included',
        ];

        return ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 4,
          ),
          title: Row(
            children: [
              Text(
                displayTitle,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (isProAudio) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                    ),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'PRO',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
          subtitle: Text(
            details.join(' • '),
            style: TextStyle(
              color: isDark ? Colors.grey[400] : Colors.grey[600],
              fontSize: 12,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(
                  Icons.play_circle_outline,
                  color: Color(0xFF10B981),
                ),
                tooltip: 'Xem ngay',
                onPressed: () => _playDirectly(fmt),
              ),
              ElevatedButton.icon(
                onPressed: () => _startDownload(fmt, isAudio),
                icon: const Icon(Icons.download, size: 16),
                label: const Text('Tải'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String? _formatLabel(String ext) {
    final normalized = ext.trim().toLowerCase();
    if (normalized.isEmpty || normalized == 'unknown') return null;
    return normalized.toUpperCase();
  }

  String? _resolutionLabel(String quality) {
    final normalized = quality.trim();
    if (normalized.isEmpty || normalized.toLowerCase() == 'unknown')
      return null;
    return normalized;
  }

  String _durationLabel(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return hours > 0
        ? '$hours:$minutes:$seconds'
        : '${duration.inMinutes}:$seconds';
  }

  Widget _buildMediaSummary() {
    final title = widget.videoTitle?.trim();
    final details = <String>[
      if (widget.duration != null) _durationLabel(widget.duration!),
      widget.siteName,
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(
        children: [
          if (widget.thumbnailUrl?.isNotEmpty ?? false) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                widget.thumbnailUrl!,
                width: 72,
                height: 48,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null && title.isNotEmpty)
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(
                  details.join(' • '),
                  style: TextStyle(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.grey[400]
                        : Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SafeArea(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[700] : Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Tùy chọn tải xuống',
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            _buildMediaSummary(),
            TabBar(
              controller: _tabController,
              labelColor: Theme.of(context).colorScheme.primary,
              unselectedLabelColor: isDark
                  ? Colors.grey[400]
                  : Colors.grey[600],
              indicatorColor: Theme.of(context).colorScheme.primary,
              tabs: const [
                Tab(icon: Icon(Icons.video_library), text: 'Video (MP4)'),
                Tab(icon: Icon(Icons.audiotrack), text: 'Âm thanh (MP3)'),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildList(_videoFormats, false),
                  _buildList(_audioFormats, true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
