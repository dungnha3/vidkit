import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/config/app_config.dart';
import 'package:video_downloader_app/features/browser/providers/browser_providers.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/services/backend_api.dart';
import 'package:video_downloader_app/services/battery_optimization_service.dart';
import 'package:video_downloader_app/services/legal_compliance_service.dart';
// ADDED: Import QualityPicker logic, though it's not a separate widget file yet.
// We will reuse the logic from browser_screen, assuming it will be extracted.

class PasteAndDownloadScreen extends ConsumerStatefulWidget { // Optional: pre-fill URL (e.g. from Share Intent)

  const PasteAndDownloadScreen({
    super.key,
    this.siteName = 'Video',
    this.siteIcon = Icons.video_library,
    this.siteColor = const Color(0xFF06B6D4),
    this.initialUrl,
  });
  final String siteName;
  final IconData siteIcon;
  final Color siteColor;
  final String? initialUrl;

  @override
  ConsumerState<PasteAndDownloadScreen> createState() => _PasteAndDownloadScreenState();
}

class _PasteAndDownloadScreenState extends ConsumerState<PasteAndDownloadScreen> {
  final _urlController = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // If an initial URL was passed (e.g., from Share Intent), pre-fill it
    if (widget.initialUrl != null && widget.initialUrl!.isNotEmpty) {
      _urlController.text = widget.initialUrl!;
    } else {
      _pasteFromClipboard(); // Auto-paste from clipboard on screen open
    }
  }

  Future<void> _pasteFromClipboard() async {
    final clipboardData = await Clipboard.getData(Clipboard.kTextPlain);
    if (clipboardData?.text != null) {
      _urlController.text = clipboardData!.text!;
    }
  }

  // FIXED: Rewritten to handle polling and show quality picker
  Future<void> _startDownload() async {
    if (_urlController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng dán liên kết trước.')));
      return;
    }
    
    setState(() => _isLoading = true);

    try {
      final initialResult = await BackendApiService().extract(_urlController.text);
      var formats = <ExtractFormat>[];
      var videoTitle = initialResult.title;

      if (initialResult.formats != null && initialResult.formats!.isNotEmpty) {
        formats = initialResult.formats!;
      } else if (initialResult.jobId != null) {
        // Handle polling
        final finalResult = await _pollForResult(initialResult.jobId!);
        if (finalResult != null && finalResult.formats != null) {
          formats = finalResult.formats!;
          videoTitle = finalResult.title ?? videoTitle;
        }
      }

      if (formats.isNotEmpty && mounted) {
        // Instead of downloading directly, show the quality picker
        _showQualityPicker(formats, videoTitle);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Không tìm thấy video nào có thể tải từ liên kết này.')));
      }

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // ADDED: Polling logic from browser_screen
  Future<ExtractResult?> _pollForResult(String jobId) async {
    final start = DateTime.now();
    while (DateTime.now().difference(start).inMilliseconds < AppConfig.maxPollTimeMs) {
      await Future.delayed(const Duration(milliseconds: AppConfig.pollIntervalMs));
      final pollResult = await BackendApiService().pollResult(jobId);
      if (pollResult.formats != null && pollResult.formats!.isNotEmpty) {
        return pollResult; // Success
      }
      if (pollResult.jobId == null) {
        return null; // Failure or completion without formats
      }
    }
    return null; // Timeout
  }

  void _showQualityPicker(List<ExtractFormat> formats, String? videoTitle) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Chọn chất lượng video', style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              ...formats.map((fmt) => ListTile(
                title: Text('${fmt.quality} (${fmt.ext})', style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
                subtitle: Text(fmt.size != null ? '${fmt.size} MB' : 'Không rõ dung lượng', style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600])),
                onTap: () async {
                  Navigator.of(ctx).pop();

                  // Check copyright consent first
                  final consentOk = await LegalComplianceService.instance.checkAndShowCopyrightConsent(context);
                  if (!consentOk) return;

                  // Request battery optimization exemption before starting download
                  BatteryOptimizationService.instance.showDialogIfNeeded(context, fileSizeMb: fmt.size);

                  final taskId = DateTime.now().millisecondsSinceEpoch.toString();
                  ref.read(downloadsListProvider.notifier).add(DownloadTask(
                    id: taskId,
                    url: fmt.url,
                    title: videoTitle != null && videoTitle.isNotEmpty
                        ? videoTitle
                        : 'Video từ ${widget.siteName}',
                  ));

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFF3F4F6),
                        content: Text('Đã bắt đầu tải xuống dưới nền!', style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        margin: const EdgeInsets.all(12),
                        action: SnackBarAction(
                          label: 'XEM',
                          textColor: const Color(0xFF06B6D4),
                          onPressed: () {
                            Navigator.of(context).pop();
                            ref.read(tabIndexProvider.notifier).setIndex(1);
                          },
                        ),
                      ),
                    );
                  }
                },
              )),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Tải từ ${widget.siteName}'),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor ?? Theme.of(context).scaffoldBackgroundColor,
        foregroundColor: isDark ? Colors.white : Colors.black87,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Dán liên kết video vào bên dưới',
              style: TextStyle(color: isDark ? const Color(0xFFA8B0BA) : Colors.grey[600], fontSize: 14),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _urlController,
              style: TextStyle(color: isDark ? Colors.white : Colors.black87),
              decoration: InputDecoration(
                hintText: 'https://',
                hintStyle: TextStyle(color: isDark ? const Color(0xFF4B5563) : Colors.grey[400]),
                filled: true,
                fillColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFF3F4F6),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                prefixIcon: Icon(widget.siteIcon, color: widget.siteColor),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.paste, color: Color(0xFF06B6D4)),
                  onPressed: _pasteFromClipboard,
                  tooltip: 'Dán từ bộ nhớ tạm',
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _startDownload,
                icon: _isLoading
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.download_rounded),
                label: Text(_isLoading ? 'ĐANG PHÂN TÍCH...' : 'TẢI XUỐNG'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.siteColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
