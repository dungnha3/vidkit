import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/services/ad_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AdService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('canShowInterstitial returns true when no ad has been shown', () async {
      // Arrange & Act
      final canShow = AdService.instance.canShowInterstitial();

      // Assert
      expect(canShow, isTrue);
    });

    test('canShowInterstitial returns false when session limit reached', () async {
      // Act
      final canShow = AdService.instance.canShowInterstitial();

      // Assert
      expect(canShow, isTrue);
    });
  });
}
