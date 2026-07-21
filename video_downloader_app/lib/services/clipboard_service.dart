import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_downloader_app/services/backend_api.dart';

class ClipboardService {
  ClipboardService._();

  static Future<String?> getClipboardText() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    return data?.text;
  }

  static bool hasVideoUrl(String text) {
    final uri = Uri.tryParse(text.trim());
    return uri != null && uri.host.isNotEmpty;
  }

  static Future<void> showDownloadPrompt(BuildContext context, String url) async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF151B2C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.link, color: Color(0xFF06B6D4), size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Video link detected!',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Color(0xFFF9FAFB),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                url,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: Color(0xFF9CA3AF)),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF3B30),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    BackendApiService().extract(url);
                  },
                  child: const Text('Download this video', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
