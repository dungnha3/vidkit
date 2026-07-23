import 'dart:io';
import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';

class DeviceMediaScreen extends StatefulWidget {
  const DeviceMediaScreen({super.key});

  @override
  State<DeviceMediaScreen> createState() => _DeviceMediaScreenState();
}

class _DeviceMediaScreenState extends State<DeviceMediaScreen> {
  List<AssetEntity> _videos = [];
  bool _isLoading = true;
  bool _hasPermission = false;

  @override
  void initState() {
    super.initState();
    _requestPermissionAndLoad();
  }

  Future<void> _requestPermissionAndLoad() async {
    final PermissionState ps = await PhotoManager.requestPermissionExtend();
    if (ps.isAuth) {
      setState(() => _hasPermission = true);
      _loadVideos();
    } else {
      setState(() {
        _isLoading = false;
        _hasPermission = false;
      });
      PhotoManager.openSetting();
    }
  }

  Future<void> _loadVideos() async {
    setState(() => _isLoading = true);
    final List<AssetPathEntity> paths = await PhotoManager.getAssetPathList(
      type: RequestType.video,
    );

    if (paths.isEmpty) {
      setState(() {
        _videos = [];
        _isLoading = false;
      });
      return;
    }

    // Get all videos from the 'Recent' album
    final List<AssetEntity> videos = await paths.first.getAssetListPaged(
      page: 0,
      size: 100, // load recent 100 videos
    );

    setState(() {
      _videos = videos;
      _isLoading = false;
    });
  }

  String _formatDuration(int seconds) {
    final duration = Duration(seconds: seconds);
    final min = duration.inMinutes;
    final sec = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$min:$sec';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        title: const Text('Video trên thiết bị'),
        backgroundColor: const Color(0xFF151B2C),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: Theme.of(context).colorScheme.primary))
          : !_hasPermission
              ? const Center(
                  child: Text(
                    'Không có quyền truy cập video',
                    style: TextStyle(color: Colors.white54),
                  ),
                )
              : _videos.isEmpty
                  ? const Center(
                      child: Text(
                        'Không tìm thấy video nào',
                        style: TextStyle(color: Colors.white54),
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.all(8),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                      ),
                      itemCount: _videos.length,
                      itemBuilder: (context, index) {
                        final asset = _videos[index];
                        return GestureDetector(
                          onTap: () async {
                            final File? file = await asset.file;
                            if (file != null && context.mounted) {
                              Navigator.of(context).pushNamed(
                                '/paste-download',
                                arguments: file.path,
                              );
                            }
                          },
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              AssetEntityImage(
                                asset,
                                isOriginal: false,
                                thumbnailSize: const ThumbnailSize.square(200),
                                fit: BoxFit.cover,
                              ),
                              Positioned(
                                bottom: 4,
                                right: 4,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.5),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    _formatDuration(asset.duration),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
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