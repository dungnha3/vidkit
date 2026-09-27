class DownloadPolicy {
  const DownloadPolicy({
    this.maxBytes = 4 * 1024 * 1024 * 1024,
    this.minimumFreeBytes = 256 * 1024 * 1024,
    this.deadline = const Duration(hours: 2),
  });

  final int maxBytes;
  final int minimumFreeBytes;
  final Duration deadline;

  void validateDeclaredSize(int bytes) {
    if (bytes > maxBytes) {
      throw DownloadPolicyException('File exceeds the 4 GB download limit.');
    }
  }

  void validateReceivedBytes(int bytes, {int? expectedRangeBytes}) {
    if (bytes > maxBytes ||
        (expectedRangeBytes != null && bytes > expectedRangeBytes)) {
      throw DownloadPolicyException(
        'Download response exceeded its byte limit.',
      );
    }
  }

  void validateAvailableBytes(int availableBytes, int requiredBytes) {
    if (availableBytes - requiredBytes < minimumFreeBytes) {
      throw const DownloadPolicyException(
        'Not enough free storage to preserve the safety reserve.',
        preserveStaging: true,
      );
    }
  }
}

class DownloadPolicyException implements Exception {
  const DownloadPolicyException(
    this.message, {
    this.preserveStaging = false,
  });

  final String message;
  final bool preserveStaging;

  @override
  String toString() => message;
}
