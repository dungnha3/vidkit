import 'package:flutter/services.dart';

class StorageCapacityService {
  const StorageCapacityService._();

  static const _channel = MethodChannel('com.nltdstudio.vidkit/storage');

  static Future<int> freeBytesForPath(String path) async {
    final bytes = await _channel.invokeMethod<int>(
      'getFreeBytes',
      <String, Object>{'path': path},
    );
    if (bytes == null || bytes < 0) {
      throw StateError('Available storage could not be determined.');
    }
    return bytes;
  }
}
