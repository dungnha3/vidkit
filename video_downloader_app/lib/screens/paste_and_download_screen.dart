import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/providers/app_providers.dart';
import 'package:video_downloader_app/services/backend_api.dart';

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

  Future<void> _pasteFromClipboard() async {
    final clipboardData = await Clipboard.getData(Clipboard.kTextPlain);
    if (clipboardData?.text != null) {
      _urlController.text = clipboardData!.text!;
    }
  }

  Future<void> _startDownload() async {
    if (_urlController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please paste a URL first.')),
      );
      return;
    }
    
    setState(() => _isLoading = true);

    // This re-uses the existing backend extraction logic
    final result = await BackendApiService().extract(_urlController.text);
    
    // For simplicity, we'll just add the first detected format to downloads.
    // A more advanced implementation would show a quality picker.
    if (result.formats != null && result.formats!.isNotEmpty) {
      final firstFormat = result.formats!.first;
      final taskId = DateTime.now().millisecondsSinceEpoch.toString();
      ref.read(downloadsListProvider.notifier).add(DownloadTask(
        id: taskId,
        url: firstFormat.url,
        title: 'Downloaded from \',
      ));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Download started! Check the Downloads tab.')),
      );
    } else {
       ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not find a downloadable video from this link.')),
      );
    }

    setState(() => _isLoading = false);
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        title: Text('Download from \', style: const TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF151B2C),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Icon(widget.siteIcon, color: widget.siteColor, size: 28),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Paste the share URL below',
              style: TextStyle(color: Color(0xFFA8B0BA), fontSize: 16),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _urlController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'e.g., https://www.facebook.com/watch?v=123...',
                hintStyle: const TextStyle(color: Color(0xFF6B7280)),
                filled: true,
                fillColor: const Color(0xFF1E293B),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF293244)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF293244)),
                ),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.paste_rounded, color: Colors.white70),
                  onPressed: _pasteFromClipboard,
                ),
              ),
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
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.siteColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 32),
            const Divider(color: Color(0xFF293244)),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(Icons.info_outline, color: Colors.grey[600], size: 20),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'This feature uses the server to analyze the link. It works best for public posts.',
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}