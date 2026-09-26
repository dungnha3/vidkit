import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/services/browser_cookie_service.dart';

void main() {
  test('clears all browser cookies through the platform operation', () async {
    var clearCalls = 0;
    final service = BrowserCookieService(
      clearAllCookies: () async => clearCalls++,
    );

    await service.clear();

    expect(clearCalls, 1);
  });

  test('reports cookie-clearing failure to the caller', () async {
    final service = BrowserCookieService(
      clearAllCookies: () async => throw StateError('Cookie store unavailable'),
    );

    await expectLater(service.clear(), throwsStateError);
  });
}
