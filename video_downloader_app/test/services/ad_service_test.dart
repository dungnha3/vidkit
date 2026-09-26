import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/services/ad_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AdService', () {
    test('interstitials stay blocked before ad requests are authorized', () {
      expect(AdService.instance.adsMayBeRequested, isFalse);
      expect(AdService.instance.canShowInterstitial(), isFalse);
    });
  });
}
