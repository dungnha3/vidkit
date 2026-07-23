import 'package:flutter/material.dart';
import 'package:video_downloader_app/services/batch_grabber.dart';

/// Bottom sheet listing scanned media with checkboxes for batch download.
class BatchDownloadSheet extends StatefulWidget {

  const BatchDownloadSheet({required this.items, required this.onDownload, super.key});
  final List<MediaItem> items;
  final void Function(List<MediaItem> selected) onDownload;

  @override
  State<BatchDownloadSheet> createState() => _BatchDownloadSheetState();
}

class _BatchDownloadSheetState extends State<BatchDownloadSheet> {
  late final Set<int> _selected = {};

  bool get _allSelected => _selected.length == widget.items.length;

  void _toggleAll() {
    setState(() {
      if (_allSelected) {
        _selected.clear();
      } else {
        _selected.addAll(List.generate(widget.items.length, (i) => i));
      }
    });
  }

  IconData _iconFor(MediaType type) {
    switch (type) {
      case MediaType.video:
        return Icons.videocam;
      case MediaType.audio:
        return Icons.audiotrack;
      case MediaType.image:
        return Icons.image;
    }
  }

  Color _colorFor(MediaType type) {
    switch (type) {
      case MediaType.video:
        return Theme.of(context).colorScheme.primary;
      case MediaType.audio:
        return const Color(0xFF22C55E);
      case MediaType.image:
        return const Color(0xFFF59E0B);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFF293244),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Found ${widget.items.length} media',
                    style: const TextStyle(
                      color: Color(0xFFF9FAFB),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: widget.items.isEmpty ? null : _toggleAll,
                  child: Text(_allSelected ? 'Deselect all' : 'Select all'),
                ),
              ],
            ),
          ),
          if (widget.items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(
                child: Text(
                  'No media found on this page',
                  style: TextStyle(color: Color(0xFF9CA3AF)),
                ),
              ),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                itemCount: widget.items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final item = widget.items[i];
                  final checked = _selected.contains(i);
                  return Material(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        setState(() {
                          checked ? _selected.remove(i) : _selected.add(i);
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        child: Row(
                          children: [
                            Checkbox(
                              value: checked,
                              onChanged: (_) {
                                setState(() {
                                  checked ? _selected.remove(i) : _selected.add(i);
                                });
                              },
                            ),
                            Icon(_iconFor(item.type), size: 20, color: _colorFor(item.type)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                item.fileName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Color(0xFFF9FAFB), fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _selected.isEmpty
                    ? null
                    : () {
                        final selected = _selected.map((i) => widget.items[i]).toList();
                        Navigator.of(context).pop();
                        widget.onDownload(selected);
                      },
                icon: const Icon(Icons.download),
                label: Text('Download (${_selected.length})'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
