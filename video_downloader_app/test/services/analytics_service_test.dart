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
}
