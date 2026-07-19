import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/config/app_config.dart';
import 'package:video_downloader_app/providers/app_providers.dart';
import 'package:video_downloader_app/services/backend_api.dart';
// ADDED: Import QualityPicker logic, though it's not a separate widget file yet.
// We will reuse the logic from browser_screen, assuming it will be extracted.

class PasteAndDownloadScreen extends ConsumerStatefulWidget {
  final String siteName;
  final IconData siteIcon;
  final Color siteColor;

  const PasteAndDownloadScreen({
    super.key,
    required this.siteName,
    required this.siteIcon,
    required this.siteColor,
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
    _pasteFromClipboard(); // Auto-paste on screen open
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

      if (initialResult.formats != null && initialResult.formats!.isNotEmpty) {
        formats = initialResult.formats!;
      } else if (initialResult.jobId != null) {
        // Handle polling
        final finalResult = await _pollForResult(initialResult.jobId!);
        if (finalResult != null && finalResult.formats != null) {
          formats = finalResult.formats!;
        }
      }

      if (formats.isNotEmpty && mounted) {
        // Instead of downloading directly, show the quality picker
        _showQualityPicker(formats);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not find a downloadable video from this link.')));
      }

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: \')));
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

  // ADDED: Quality picker logic
  void _showQualityPicker(List<ExtractFormat> formats) {
    // This is a simplified version. A real implementation would reuse a shared widget.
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
              const Text('Select Quality', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              ...formats.map((fmt) => ListTile(
                title: Text('\ (\)', style: const TextStyle(color: Colors.white)),
                subtitle: Text(fmt.size != null ? '\ MB' : 'Size unknown', style: const TextStyle(color: Colors.grey)),
                onTap: () {
                  final taskId = DateTime.now().millisecondsSinceEpoch.toString();
                  ref.read(downloadsListProvider.notifier).add(DownloadTask(
                    id: taskId,
                    url: fmt.url,
                    title: 'Downloaded from \',
                  ));
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Download started!')));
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
    // ... (build method remains mostly the same)
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        title: Text('Download from \'),
        backgroundColor: const Color(0xFF151B2C),
        // ...
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          // ...
          children: [
            TextField(
              controller: _urlController,
              // ...
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _startDownload,
                icon: _isLoading 
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.download_rounded),
                label: Text(_isLoading ? 'ANALYZING LINK...' : 'DOWNLOAD'),
                // ...
              ),
            ),
            // ...
          ],
        ),
      ),
    );
  }
}
