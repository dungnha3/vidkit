import 'dart:io';

class PlaylistMediaResolution {
  const PlaylistMediaResolution({
    required this.playablePaths,
    required this.missingPaths,
    required this.selectedIndex,
  });

  final List<String> playablePaths;
  final List<String> missingPaths;
  final int? selectedIndex;

  bool get allMissing => playablePaths.isEmpty && missingPaths.isNotEmpty;
}

Future<PlaylistMediaResolution> resolvePlaylistMedia(
  List<String> paths, {
  int? selectedIndex,
}) async {
  final playablePaths = <String>[];
  final missingPaths = <String>[];
  int? resolvedSelectedIndex;

  for (var index = 0; index < paths.length; index++) {
    final path = paths[index];
    if (await _isPlayablePath(path)) {
      if (index == selectedIndex) {
        resolvedSelectedIndex = playablePaths.length;
      }
      playablePaths.add(path);
    } else {
      missingPaths.add(path);
    }
  }

  if (selectedIndex != null &&
      resolvedSelectedIndex == null &&
      playablePaths.isNotEmpty) {
    resolvedSelectedIndex = selectedIndex.clamp(0, playablePaths.length - 1);
  }

  return PlaylistMediaResolution(
    playablePaths: List.unmodifiable(playablePaths),
    missingPaths: List.unmodifiable(missingPaths),
    selectedIndex: resolvedSelectedIndex,
  );
}

Future<bool> _isPlayablePath(String path) async {
  final uri = Uri.tryParse(path);
  if (uri != null &&
      const {'http', 'https', 'rtmp', 'rtsp', 'mms'}.contains(uri.scheme)) {
    return true;
  }

  final file = uri?.scheme == 'file' ? File.fromUri(uri!) : File(path);
  try {
    return await file.exists();
  } on FileSystemException {
    return false;
  }
}
