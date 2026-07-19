import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/subscription_provider.dart';
import '../services/feature_gate.dart';
import '../services/vault_service.dart';
import '../services/audio_extractor.dart';
import '../services/thumbnail_service.dart';
import '../widgets/micro_animations.dart';
import 'fake_vault_screen.dart';
import 'player_screen.dart';
import 'vault_screen.dart';

class FilesScreen extends ConsumerStatefulWidget {
  const FilesScreen({super.key});

  @override
  ConsumerState<FilesScreen> createState() => _FilesScreenState();
}

class _FilesScreenState extends ConsumerState<FilesScreen> {
  List<FileSystemEntity> _files = [];
  Map<String, String> _thumbnails = {};
  bool _loading = false;
  bool _hasVaultPin = false;

  @override
  void initState() {
    super.initState();
    _loadFiles();
    _checkVaultPin();
  }

  Future<void> _checkVaultPin() async {
    final has = await VaultService.hasPin();
    if (mounted) setState(() => _hasVaultPin = has);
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
        setState(() {
          _files = [];
          _thumbnails = {};
        });
        return;
      }
      final all = appDir.listSync().where((e) => e is File && e.statSync().size > 0).toList();
      all.sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));

      final Map<String, String> thumbs = {};
      for (final f in all) {
        final path = await ThumbnailService.getThumbnailPath(f.path);
        if (await File(path).exists()) {
          thumbs[f.path] = path;
        }
      }

      setState(() {
        _files = all;
        _thumbnails = thumbs;
      });
    } catch (_) {
      setState(() {
        _files = [];
        _thumbnails = {};
      });
    } finally {
      setState(() => _loading = false);
    }
  }

  void _openSecureVault() {
    if (!FeatureGate.canUseVault(ref.read(subscriptionProvider))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Secure Vault is a Pro feature â€” upgrade or watch an ad to unlock')),
      );
      return;
    }
    final pinCtrl = TextEditingController();
    final decoyCtrl = TextEditingController();
    final setupMode = !_hasVaultPin;
    final title = setupMode ? 'Set Vault PIN' : 'Secure Vault PIN';
    final subtitle = setupMode
        ? 'Create a 4-digit PIN to protect your private videos'
        : 'Enter your PIN to access the private folder';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF151B2C), // surface
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), // radius.l
        
        backgroundColor: const Color(0xFF151B2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.lock, color: setupMode ? const Color(0xFF06B6D4) : const Color(0xFFFF3B30)),
            const SizedBox(width: 8),
            Text(title, style: const TextStyle(color: Colors.white)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              subtitle,
              style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: pinCtrl,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 4,
              style: const TextStyle(color: Colors.white, fontSize: 24, letterSpacing: 16),
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                counterText: '',
                hintText: setupMode ? 'Real PIN' : 'PIN',
                hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
              ),
            ),
            if (setupMode) ...[
              const SizedBox(height: 12),
              TextField(
                controller: decoyCtrl,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                style: const TextStyle(color: Colors.white, fontSize: 24, letterSpacing: 16),
                textAlign: TextAlign.center,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  counterText: '',
                  hintText: 'Decoy PIN (fake unlock)',
                  hintStyle: TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            child: const Text('Cancel'),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: setupMode ? const Color(0xFF06B6D4) : const Color(0xFFFF3B30),
            ),
            child: Text(setupMode ? 'Create' : 'Access'),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final pin = pinCtrl.text.trim();
              if (pin.length != 4) return;

              if (setupMode) {
                await VaultService.setPin(pin);
                final decoy = decoyCtrl.text.trim();
                if (decoy.length == 4 && decoy != pin) {
                  await VaultService.setDecoyPin(decoy);
                }
                setState(() => _hasVaultPin = true);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Vault PIN created!'),
                      backgroundColor: Color(0xFF22C55E),
                    ),
                  );
                }
              } else {
                // Check decoy PIN first
                final isDecoy = await VaultService.verifyDecoyPin(pin);
                if (isDecoy) {
                  if (context.mounted) {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const FakeVaultScreen()),
                    );
                  }
                  return;
                }

                // Check real PIN
                final isReal = await VaultService.verifyPin(pin);
                if (isReal) {
                  if (context.mounted) {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const VaultScreen()),
                    );
                  }
                } else {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Incorrect PIN!'),
                        backgroundColor: Color(0xFFEF4444),
                      ),
                    );
                  }
                }
              }
            },
          ),
        ],
      ),
    );
  }
  Future<void> _moveToVault(File file) async {
    if (!FeatureGate.canUseVault(ref.read(subscriptionProvider))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Secure Vault is a Pro feature â€” upgrade or watch an ad to unlock')),
      );
      return;
    }
    final has = await VaultService.hasPin();
    if (!has) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please setup your Vault PIN first by clicking the Lock icon in the header')),
        );
      }
      return;
    }
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator(color: Color(0xFFFF3B30))),
    );
    try {
      await VaultService.moveToVault(file);
      await _loadFiles();
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('File moved to secure vault successfully!'),
            backgroundColor: Color(0xFF22C55E),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error moving to vault: $e')),
        );
      }
    }
  }

  Future<void> _extractAudio(File file) async {
    final filename = file.uri.pathSegments.last;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Extracting audio from $filename...')),
    );
    final outputPath = await AudioExtractor.extract(file.path);
    if (!mounted) return;
    if (outputPath != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Audio saved: ${outputPath.split('/').last}'),
          backgroundColor: const Color(0xFF22C55E),
        ),
      );
      _loadFiles();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Audio extraction failed'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
    }
  }

  Future<void> _renameFile(File file) async {
    final controller = TextEditingController(text: file.uri.pathSegments.last);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
          backgroundColor: const Color(0xFF151B2C), // surface
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), // radius.l
        
        backgroundColor: const Color(0xFF151B2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Rename File', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'New file name...',
            hintStyle: TextStyle(color: Colors.grey),
          ),
        ),
        actions: [
          TextButton(
            child: const Text('Cancel'),
            onPressed: () => Navigator.of(context).pop(),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF3B30)),
            child: const Text('Rename'),
            onPressed: () {
              try {
                final newName = controller.text.trim();
                if (newName.isNotEmpty) {
                  final newPath = '${file.parent.path}/$newName';
                  file.renameSync(newPath);
                  _loadFiles();
                }
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Rename error: $e')),
                );
              }
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }

  Future<void> _deleteFile(File file) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
          backgroundColor: const Color(0xFF151B2C), // surface
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), // radius.l
        
        backgroundColor: const Color(0xFF151B2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete File', style: TextStyle(color: Colors.white)),
        content: const Text('Are you sure you want to delete this file permanently?', style: TextStyle(color: Colors.grey)),
        actions: [
          TextButton(
            child: const Text('Cancel'),
            onPressed: () => Navigator.of(context).pop(),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
            child: const Text('Delete'),
            onPressed: () {
              try {
                file.deleteSync();
                _loadFiles();
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Delete error: $e')),
                );
              }
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        title: const Text(
          'Files',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: const Color(0xFF151B2C),
        elevation: 0,
        actions: [
          IconButton(icon: const Icon(Icons.refresh, size: 20), onPressed: _loadFiles),
          IconButton(
            icon: const Icon(Icons.lock_outline, size: 20, color: Color(0xFFFF3B30)),
            onPressed: _openSecureVault,
            tooltip: 'Secure Vault',
          ),
          IconButton(
            icon: const Icon(Icons.bug_report, size: 20, color: Colors.grey),
            onPressed: () => FirebaseCrashlytics.instance.crash(),
            tooltip: 'Test Crashlytics',
          ),
        ],
      ),
      body: _loading
          ? const ShimmerFileGrid()
          : _files.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.video_library_outlined, size: 64, color: Colors.grey[700]),
                      const SizedBox(height: 16),
                      Text('No video files yet',
                        style: TextStyle(color: Colors.grey[400], fontSize: 16, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 6),
                      Text('Download a video to see it here',
                        style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF3B30),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        ),
                        onPressed: _loadFiles,
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('Refresh'),
                      ),
                    ],
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.95,
                  ),
                  itemCount: _files.length,
                  itemBuilder: (context, i) {
                    final file = File(_files[i].path);
                    final stat = file.statSync();
                    final size = stat.size / 1024 / 1024;
                    final filename = file.uri.pathSegments.last;

                    return Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF293244), width: 1),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Stack(
                              children: [
                                // Video frame placeholder
                                InkWell(
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => PlayerScreen(
                                        filePath: file.path,
                                        title: filename,
                                      ),
                                    ),
                                  ),
                                  child: Container(
                                    width: double.infinity,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF151B2C),
                                      borderRadius: BorderRadius.vertical(top: Radius.circular(11)),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          if (_thumbnails.containsKey(file.path))
                                            Image.file(
                                              File(_thumbnails[file.path]!),
                                              fit: BoxFit.cover,
                                            ),
                                          Center(
                                            child: Container(
                                              padding: const EdgeInsets.all(4),
                                              decoration: BoxDecoration(
                                                color: Colors.black.withOpacity(0.5),
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(Icons.play_arrow, size: 28, color: Colors.white),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                // Quality Badge
                                Positioned(
                                  top: 8,
                                  left: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.6),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'MP4',
                                      style: TextStyle(color: Color(0xFF06B6D4), fontSize: 9, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        filename,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 13, color: Color(0xFFF9FAFB), fontWeight: FontWeight.w600),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${size.toStringAsFixed(1)} MB',
                                        style: const TextStyle(fontSize: 11, color: Color(0xFF9CA3AF)),
                                      ),
                                    ],
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  icon: const Icon(Icons.more_vert, size: 18, color: Color(0xFF9CA3AF)),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  color: const Color(0xFF151B2C),
                                  onSelected: (val) {
                                    if (val == 'play') {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => PlayerScreen(
                                            filePath: file.path,
                                            title: filename,
                                          ),
                                        ),
                                      );
                                    } else if (val == 'vault') {
                                      _moveToVault(file);
                                    } else if (val == 'extract') {
                                      _extractAudio(file);
                                    } else if (val == 'rename') {
                                      _renameFile(file);
                                    } else if (val == 'delete') {
                                      _deleteFile(file);
                                    }
                                  },
                                  itemBuilder: (context) => [
                                    const PopupMenuItem(
                                      value: 'play',
                                      child: Row(
                                        children: [
                                          Icon(Icons.play_arrow, size: 18, color: Color(0xFF9CA3AF)),
                                          SizedBox(width: 8),
                                          Text('Play', style: TextStyle(color: Color(0xFFF9FAFB))),
                                        ],
                                      ),
                                    ),
                                    const PopupMenuItem(
                                      value: 'vault',
                                      child: Row(
                                        children: [
                                          Icon(Icons.lock_outline, size: 18, color: Color(0xFFFF3B30)),
                                          SizedBox(width: 8),
                                          Text('Move to Vault', style: TextStyle(color: Color(0xFFF9FAFB))),
                                        ],
                                      ),
                                    ),
                                    const PopupMenuItem(
                                      value: 'extract',
                                      child: Row(
                                        children: [
                                          Icon(Icons.audiotrack, size: 18, color: Color(0xFF9CA3AF)),
                                          SizedBox(width: 8),
                                          Text('Extract Audio', style: TextStyle(color: Color(0xFFF9FAFB))),
                                        ],
                                      ),
                                    ),
                                    const PopupMenuItem(
                                      value: 'rename',
                                      child: Row(
                                        children: [
                                          Icon(Icons.edit_outlined, size: 18, color: Color(0xFF9CA3AF)),
                                          SizedBox(width: 8),
                                          Text('Rename', style: TextStyle(color: Color(0xFFF9FAFB))),
                                        ],
                                      ),
                                    ),
                                    const PopupMenuItem(
                                      value: 'delete',
                                      child: Row(
                                        children: [
                                          Icon(Icons.delete_outline, size: 18, color: Color(0xFFEF4444)),
                                          SizedBox(width: 8),
                                          Text('Delete', style: TextStyle(color: Color(0xFFEF4444))),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}

