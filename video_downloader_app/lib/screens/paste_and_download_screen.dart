import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/config/app_config.dart';
import 'package:video_downloader_app/providers/app_providers.dart';
import 'package:video_downloader_app/services/backend_api.dart';
import 'package:video_downloader_app/services/battery_optimization_service.dart';
import '../services/legal_compliance_service.dart';
// ADDED: Import QualityPicker logic, though it's not a separate widget file yet.
// We will reuse the logic from browser_screen, assuming it will be extracted.

class PasteAndDownloadScreen extends ConsumerStatefulWidget {
  final String siteName;
  final IconData siteIcon;
  final Color siteColor;
  final String? initialUrl; // Optional: pre-fill URL (e.g. from Share Intent)

  const PasteAndDownloadScreen({
    super.key,
    this.siteName = 'Video',
    this.siteIcon = Icons.video_library,
    this.siteColor = const Color(0xFF06B6D4),
    this.initialUrl,
  });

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
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please paste a URL first.')));
      return;
    }
    
    setState(() => _isLoading = true);

    try {
      final initialResult = await BackendApiService().extract(_urlController.text);
      List<ExtractFormat> formats = [];
      String? videoTitle = initialResult.title;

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
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not find a downloadable video from this link.')));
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
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF151B2C),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Chọn chất lượng video', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              ...formats.map((fmt) => ListTile(
                title: Text('${fmt.quality} (${fmt.ext})', style: const TextStyle(color: Colors.white)),
                subtitle: Text(fmt.size != null ? '${fmt.size} MB' : 'Không rõ dung lượng', style: const TextStyle(color: Colors.grey)),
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
                        backgroundColor: const Color(0xFF1E293B),
                        content: const Text('Đã bắt đầu tải xuống dưới nền!', style: TextStyle(color: Colors.white)),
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
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        title: Text('Download from ${widget.siteName}'),
        backgroundColor: const Color(0xFF151B2C),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Paste video link below',
              style: TextStyle(color: Color(0xFFA8B0BA), fontSize: 14),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _urlController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'https://',
                hintStyle: const TextStyle(color: Color(0xFF4B5563)),
                filled: true,
                fillColor: const Color(0xFF1E293B),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                prefixIcon: Icon(widget.siteIcon, color: widget.siteColor),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.paste, color: Color(0xFF06B6D4)),
                  onPressed: _pasteFromClipboard,
                  tooltip: 'Paste from clipboard',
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
                label: Text(_isLoading ? 'ANALYZING LINK...' : 'DOWNLOAD'),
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
