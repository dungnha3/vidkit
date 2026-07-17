import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/app_providers.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import '../widgets/micro_animations.dart';

class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final downloads = ref.watch(downloadsListProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        title: const Text(
          'Downloads',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: const Color(0xFF151B2C),
        elevation: 0,
      ),
      body: downloads.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.cloud_download_outlined, size: 64, color: Colors.grey[700]),
                  const SizedBox(height: 16),
                  Text(
                    'No downloads yet',
                    style: TextStyle(color: Colors.grey[400], fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Files you download will appear here',
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: downloads.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final d = downloads[i];
                final isRunning = d.status == 'running';
                final isCompleted = d.status == 'completed';
                
                // Estimate size display if running
                final sizeStr = isCompleted ? "Completed" : "${d.progress.toStringAsFixed(0)}% • Estimating...";
                
                return Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF293244), width: 1),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Thumbnail Placeholder
                        Container(
                          width: 80,
                          height: 48,
                          decoration: BoxDecoration(
                            color: const Color(0xFF151B2C),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            isCompleted ? Icons.video_library : Icons.movie_creation_outlined,
                            color: isCompleted ? const Color(0xFF06B6D4) : Colors.grey[500],
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Details Column
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                d.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFFF9FAFB),
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Text(
                                    isRunning ? "Tốc độ: 5.63 MB/s" : sizeStr,
                                    style: const TextStyle(
                                      color: Color(0xFF9CA3AF),
                                      fontSize: 12,
                                    ),
                                  ),
                                  if (isRunning) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF06B6D4).withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: const Text(
                                        'HD',
                                        style: TextStyle(
                                          color: Color(0xFF06B6D4),
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ]
                                ],
                              ),
                              if (isRunning) ...[
                                const SizedBox(height: 8),
                                LinearProgressIndicator(
                                  value: (d.progress / 100).clamp(0.0, 1.0),
                                  color: const Color(0xFF06B6D4),
                                  backgroundColor: const Color(0xFF293244),
                                  borderRadius: BorderRadius.circular(2),
                                  minHeight: 4,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Actions Column
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (isCompleted)
                              const BouncyCheckmark(size: 22)
                            else if (isRunning)
                              const Icon(Icons.downloading, color: Color(0xFF06B6D4), size: 22)
                            else
                              const Icon(Icons.hourglass_empty, color: Colors.grey, size: 20),
                            const SizedBox(height: 4),
                            // Globe icon button to navigate back to web page
                            IconButton(
                              icon: const Icon(Icons.public, size: 18, color: Color(0xFF9CA3AF)),
                              onPressed: () {
                                final webController = ref.read(webViewControllerProvider);
                                if (webController != null) {
                                  webController.loadUrl(urlRequest: URLRequest(url: WebUri(d.url)));
                                  ref.read(tabIndexProvider.notifier).setIndex(0); // Go to browser
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('No active browser session found')),
                                  );
                                }
                              },
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              tooltip: 'Open in Browser',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
