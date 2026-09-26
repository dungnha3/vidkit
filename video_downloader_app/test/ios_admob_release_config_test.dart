import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('iOS release AdMob app ID is injected and validated fail-closed', () {
    final infoPlist = File('ios/Runner/Info.plist').readAsStringSync();
    final project = File(
      'ios/Runner.xcodeproj/project.pbxproj',
    ).readAsStringSync();
    final validator = File(
      'ios/scripts/validate_release_config.sh',
    ).readAsStringSync();
    final releaseConfig = File(
      'ios/Flutter/Release.xcconfig',
    ).readAsStringSync();
    final productionConfig = File(
      'ios/Flutter/Production.xcconfig',
    ).readAsStringSync();

    expect(infoPlist, contains(r'<string>$(ADMOB_APP_ID_IOS)</string>'));
    expect(
      infoPlist,
      isNot(contains('ca-app-pub-3940256099942544~1458002511')),
    );
    expect(project, contains('Validate Release Configuration'));
    expect(project, contains('scripts/validate_release_config.sh'));
    expect(
      'ca-app-pub-3940256099942544~1458002511'.allMatches(project),
      hasLength(2),
      reason: 'Only Debug and Profile may embed the Google test app ID.',
    );
    expect(validator, contains(r'CONFIGURATION'));
    expect(validator, contains(r'ADMOB_APP_ID_IOS'));
    expect(validator, contains('ca-app-pub-3940256099942544'));
    expect(validator, contains('exit 1'));
    expect(releaseConfig, contains('#include "Production.xcconfig"'));
    expect(productionConfig, contains('ADMOB_APP_ID_IOS ='));
    expect(
      productionConfig,
      isNot(contains('ca-app-pub-3940256099942544')),
      reason: 'Release configuration must not default to a Google test ID.',
    );
  });
}
