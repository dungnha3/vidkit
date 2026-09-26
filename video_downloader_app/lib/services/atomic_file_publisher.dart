import 'dart:io';

import 'atomic_file_publisher_stub.dart'
    if (dart.library.io) 'atomic_file_publisher_io.dart'
    as implementation;

/// Publishes a complete file at [destination] without replacing an existing
/// filesystem entry.
///
/// Returns `false` when the destination was already claimed. Any other
/// filesystem failure is surfaced to the caller.
bool publishFileNoReplace(File source, File destination) =>
    implementation.publishFileNoReplace(source, destination);
