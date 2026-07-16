import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'player_screen.dart';

class FilesScreen extends StatefulWidget {
  const FilesScreen({super.key});

  @override
  State<FilesScreen> createState() => _FilesScreenState();
}

class _FilesScreenState extends State<FilesScreen> {
  List<FileSystemEntity> _files = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadFiles();
  }

  Future<void> _loadFiles() async {
    // Request storage permission for Android 13+
    if (await Permission.videos.isDenied) {
      await Permission.videos.request();
    }

    setState(() => _loading = true);
    try {
      final appDir = await getExternalStorageDirectory();
      if (appDir == null) {
        setState(() => _files = []);
        return;
      }
      final all = appDir.listSync().where((e) => e is File && e.statSync().size > 0).toList();
      all.sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
      setState(() => _files = all);
    } catch (_) {
      setState(() => _files = []);
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Files'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadFiles),
          // Temporary: test Firebase Crashlytics reporting
          IconButton(
            icon: const Icon(Icons.bug_report, size: 20),
            onPressed: () => FirebaseCrashlytics.instance.crash(),
            tooltip: 'Test Crashlytics',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _files.isEmpty
              ? const Center(child: Text('No files found'))
              : GridView.count(
                  crossAxisCount: 2,
                  padding: const EdgeInsets.all(8),
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  children: _files.map((e) {
                    final file = File(e.path);
                    final stat = file.statSync();
                    final size = stat.size / 1024 / 1024;
                    return Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PlayerScreen(
                                    filePath: e.path,
                                    title: file.uri.pathSegments.last,
                                  ),
                                ),
                              ),
                              child: Container(
                                width: double.infinity,
                                color: Colors.grey[900],
                                child: const Icon(Icons.play_circle_fill, size: 48, color: Colors.white54),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(file.uri.pathSegments.last, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                                const SizedBox(height: 4),
                                Text('${size.toStringAsFixed(1)} MB', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
    );
  }
}
