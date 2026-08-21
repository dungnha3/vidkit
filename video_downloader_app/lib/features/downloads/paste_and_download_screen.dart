import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_downloader_app/core/security/network_destination_policy.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:video_downloader_app/features/browser/providers/tabs_provider.dart';
import 'package:video_downloader_app/features/browser/providers/browser_providers.dart';
import 'package:video_downloader_app/models/extract_format.dart';
import 'package:video_downloader_app/features/downloads/widgets/quality_picker_sheet.dart';
import 'package:video_downloader_app/widgets/no_ads_button.dart';
// We will reuse the logic from browser_screen, assuming it will be extracted.

class PasteAndDownloadScreen extends ConsumerStatefulWidget {
  // Optional: pre-fill URL (e.g. from Share Intent)

  PasteAndDownloadScreen({
    super.key,
    this.siteName = 'Video',
    this.siteIcon = Icons.video_library,
    this.siteColor,
    this.initialUrl,
  });
  final String siteName;
  final IconData siteIcon;
  final Color? siteColor;
  final String? initialUrl;

  @override
  ConsumerState<PasteAndDownloadScreen> createState() =>
      _PasteAndDownloadScreenState();
}

class _PasteAndDownloadScreenState
    extends ConsumerState<PasteAndDownloadScreen> {
  late TextEditingController _urlController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: widget.initialUrl);
    if (widget.initialUrl != null && widget.initialUrl!.isNotEmpty) {
      // If initialUrl is a local file path, automatically show picker
      if (widget.initialUrl!.startsWith('/')) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _processLocalFile(widget.initialUrl!);
        });
      } else {
        _startDownload();
      }
    } else {
      _pasteFromClipboard(); // Auto-paste from clipboard on screen open
    }
  }

  void _processLocalFile(String path) {
    final file = File(path);
    if (!file.existsSync()) return;
    final formats = [
      ExtractFormat(
        url: path,
        ext: path.split('.').last,
        quality: 'Local',
        size: file.lengthSync() ~/ (1024 * 1024),
      ),
    ];
    _showQualityPicker(formats, path.split('/').last);
  }

  Future<void> _pickLocalVideo() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.video);
    if (result != null && result.files.single.path != null) {
      _processLocalFile(result.files.single.path!);
    }
  }

  Future<void> _pasteFromClipboard() async {
    final clipboardData = await Clipboard.getData(Clipboard.kTextPlain);
    if (clipboardData?.text != null) {
      _urlController.text = clipboardData!.text!;
    }
  }

  Future<void> _startDownload() async {
    if (_urlController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng dán liên kết trước.')),
      );
      return;
    }

    final url = _urlController.text.trim();
    final uri = Uri.tryParse(url);
    try {
      if (uri == null) throw const NetworkDestinationException('Invalid URL.');
      await NetworkDestinationPolicy.validate(uri);
    } on NetworkDestinationException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
      return;
    }

    // Redirect to browser screen where the native extractor will handle it
    ref.read(tabsProvider.notifier).addTab(url);
    ref.read(tabIndexProvider.notifier).setIndex(0); // Go to browser tab
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _showQualityPicker(List<ExtractFormat> formats, String? videoTitle) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF1E293B)
              : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: QualityPickerSheet(
          formats: formats,
          videoTitle: videoTitle,
          siteName: widget.siteName,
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
        backgroundColor:
            Theme.of(context).appBarTheme.backgroundColor ??
            Theme.of(context).scaffoldBackgroundColor,
        foregroundColor: Theme.of(context).colorScheme.primary,
        elevation: 0,
        actions: const [NoAdsButton(), SizedBox(width: 16)],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Dán liên kết video vào bên dưới',
              style: TextStyle(
                color: isDark ? const Color(0xFFA8B0BA) : Colors.grey[600],
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _urlController,
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
              decoration: InputDecoration(
                hintText: 'https://',
                hintStyle: TextStyle(
                  color: isDark ? const Color(0xFF4B5563) : Colors.grey[400],
                ),
                filled: true,
                fillColor: isDark
                    ? const Color(0xFF1E293B)
                    : const Color(0xFFF3F4F6),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                prefixIcon: Icon(widget.siteIcon, color: widget.siteColor),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(
                        Icons.paste,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      onPressed: _pasteFromClipboard,
                      tooltip: 'Dán từ bộ nhớ tạm',
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.video_library,
                        color: Color(0xFF10B981),
                      ),
                      onPressed: _pickLocalVideo,
                      tooltip: 'Chọn video từ thiết bị',
                    ),
                  ],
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
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.download_rounded),
                label: Text(_isLoading ? 'ĐANG PHÂN TÍCH...' : 'TẢI XUỐNG'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.siteColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
