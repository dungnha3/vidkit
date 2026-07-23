import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/services/social_features_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SocialFeaturesService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('instance returns valid SocialFeaturesService singleton', () {
      final instance = SocialFeaturesService.instance;
      expect(instance, isNotNull);
    });
  });
}
