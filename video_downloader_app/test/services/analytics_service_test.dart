import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/services/analytics_service.dart';

void main() {
  group('DiagnosticsCollectionControls', () {
    test(
      'revoking consent disables collection and clears local data',
      () async {
        final calls = <String>[];
        final controls = DiagnosticsCollectionControls(
          setAnalyticsCollectionEnabled: (enabled) async =>
              calls.add('analytics:$enabled'),
          setCrashlyticsCollectionEnabled: (enabled) async =>
              calls.add('crashlytics:$enabled'),
          resetAnalyticsData: () async => calls.add('reset-analytics'),
          deleteUnsentCrashReports: () async =>
              calls.add('delete-unsent-crashes'),
        );

        await controls.applyConsent(false);

        expect(calls, [
          'analytics:false',
          'crashlytics:false',
          'reset-analytics',
          'delete-unsent-crashes',
        ]);
      },
    );

    test(
      'granting consent deletes opt-out crash reports before enabling',
      () async {
        final calls = <String>[];
        final controls = DiagnosticsCollectionControls(
          setAnalyticsCollectionEnabled: (enabled) async =>
              calls.add('analytics:$enabled'),
          setCrashlyticsCollectionEnabled: (enabled) async =>
              calls.add('crashlytics:$enabled'),
          resetAnalyticsData: () async => calls.add('reset-analytics'),
          deleteUnsentCrashReports: () async =>
              calls.add('delete-unsent-crashes'),
        );

        await controls.applyConsent(true);

        expect(calls, [
          'delete-unsent-crashes',
          'analytics:true',
          'crashlytics:true',
        ]);
      },
    );

    test(
      'revocation still attempts every cleanup step after one fails',
      () async {
        final calls = <String>[];
        final controls = DiagnosticsCollectionControls(
          setAnalyticsCollectionEnabled: (enabled) async {
            calls.add('analytics:$enabled');
            throw StateError('Analytics unavailable');
          },
          setCrashlyticsCollectionEnabled: (enabled) async =>
              calls.add('crashlytics:$enabled'),
          resetAnalyticsData: () async => calls.add('reset-analytics'),
          deleteUnsentCrashReports: () async =>
              calls.add('delete-unsent-crashes'),
        );

        await expectLater(controls.applyConsent(false), throwsStateError);

        expect(calls, [
          'analytics:false',
          'crashlytics:false',
          'reset-analytics',
          'delete-unsent-crashes',
        ]);
      },
    );
  });

  group('AnalyticsService.sanitizeErrorForTelemetry', () {
    test('redacts URLs, filesystem paths, and credential parameters', () {
      const raw =
          'GET https://cdn.example.com/video.mp4?token=secret123 failed reading '
          '/storage/emulated/0/Movies/VidKit/clip.mp4 and C:\\Users\\bob\\a.mp4 auth=abc';

      final sanitized = AnalyticsService.sanitizeErrorForTelemetry(raw);

      expect(sanitized, contains('[url]'));
      expect(sanitized, contains('[path]'));
      expect(sanitized, isNot(contains('cdn.example.com')));
      expect(sanitized, isNot(contains('secret123')));
      expect(sanitized, isNot(contains('/storage/emulated')));
      expect(sanitized, isNot(contains(r'C:\Users\bob')));
      expect(sanitized, isNot(contains('auth=abc')));
    });

    test('clamps output length to 100 characters', () {
      final sanitized = AnalyticsService.sanitizeErrorForTelemetry(
        'Error ' * 40,
      );
      expect(sanitized.length, lessThanOrEqualTo(100));
    });
  });
}
