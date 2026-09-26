import 'package:flutter/foundation.dart';

/// Centralized, process-scoped task ID generator.
///
/// Combines microsecond epoch timestamp with a monotonic integer counter
/// to guarantee uniqueness for rapid successive creations across single
/// and batch download paths within the same application process.
class TaskIdGenerator {
  static int _counter = 0;

  /// Generates a single collision-resistant task ID.
  static String generateId() {
    final nowMicros = DateTime.now().microsecondsSinceEpoch;
    final seq = ++_counter;
    return '${nowMicros}_$seq';
  }

  /// Generates [count] collision-resistant task IDs in a batch.
  static List<String> generateBatchIds(int count) {
    return List.generate(count, (_) => generateId());
  }

  @visibleForTesting
  static void resetForTesting() {
    _counter = 0;
  }
}
