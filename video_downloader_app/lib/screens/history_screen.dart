import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/history_provider.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        title: const Text('History', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: const Color(0xFF151B2C),
        actions: [
          if (history.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep, size: 20),
              onPressed: () => ref.read(historyProvider.notifier).clear(),
            ),
        ],
      ),
      body: history.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.history, size: 48, color: Colors.grey[700]),
                  const SizedBox(height: 16),
                  Text('No browsing history', style: TextStyle(color: Colors.grey[400], fontSize: 16)),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: history.length,
              separatorBuilder: (_, _) => const Divider(color: Color(0xFF293244), height: 1),
              itemBuilder: (_, i) {
                final item = history[i];
                return ListTile(
                  title: Text(item.title, style: const TextStyle(color: Color(0xFFF9FAFB), fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(item.url, style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
                  leading: const Icon(Icons.language, color: Color(0xFF9CA3AF), size: 20),
                );
              },
            ),
    );
  }
}
