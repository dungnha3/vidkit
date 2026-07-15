import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/app_providers.dart';

class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final downloads = ref.watch(downloadsListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Downloads')),
      body: downloads.isEmpty
          ? const Center(child: Text('No downloads yet'))
          : ListView.builder(
              itemCount: downloads.length,
              itemBuilder: (context, i) {
                final d = downloads[i];
                return ListTile(
                  title: Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: d.status == 'running'
                      ? LinearProgressIndicator(value: (d.progress / 100).clamp(0, 1))
                      : Text(d.status),
                  trailing: d.status == 'completed'
                      ? const Icon(Icons.check_circle, color: Colors.green)
                      : const Icon(Icons.hourglass_empty),
                );
              },
            ),
    );
  }
}
