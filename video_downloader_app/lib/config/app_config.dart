class AppConfig {
  const AppConfig._();

  /// Backend API base URL for extractor service.
  /// In production, this should be set via Firebase Remote Config.
  static const String backendBaseUrl = 'https://api.videodownload.app';

  /// Timeout for extract request in seconds.
  static const int extractTimeout = 15;

  /// Polling interval in milliseconds when backend returns 202.
  static const int pollIntervalMs = 1500;

  /// Maximum total polling time in milliseconds.
  static const int maxPollTimeMs = 45000;
}
