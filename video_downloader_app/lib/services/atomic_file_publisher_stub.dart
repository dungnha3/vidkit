import 'dart:io';

bool publishFileNoReplace(File source, File destination) {
  throw UnsupportedError(
    'Atomic no-replace file publication is unavailable on this platform',
  );
}
