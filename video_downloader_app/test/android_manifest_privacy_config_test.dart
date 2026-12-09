import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Android manifest exposes only media and foreground capabilities in use', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();

    expect(
      manifest,
      contains('android.permission.READ_MEDIA_VIDEO'),
      reason: 'The device video library needs broad video access.',
    );
    expect(manifest, isNot(contains('android.permission.READ_MEDIA_IMAGES')));
    expect(manifest, isNot(contains('android.permission.READ_MEDIA_AUDIO')));

    expect(
      manifest,
      contains('android.permission.FOREGROUND_SERVICE_DATA_SYNC'),
    );
    expect(
      manifest,
      contains('android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK'),
    );
    expect(
      manifest,
      isNot(contains('android.permission.FOREGROUND_SERVICE_MEDIA_PROJECTION')),
    );

    expect(manifest, isNot(contains('android:showWhenLocked="true"')));
    expect(manifest, isNot(contains('android:turnScreenOn="true"')));
    expect(manifest, contains('android:allowBackup="false"'));
    expect(manifest, contains('android:fullBackupContent="@xml/backup_rules"'));
    expect(
      manifest,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
  });

  test('Android backup and data extraction rules exclude private domains', () {
    final backupRules = File(
      'android/app/src/main/res/xml/backup_rules.xml',
    ).readAsStringSync();
    final extractionRules = File(
      'android/app/src/main/res/xml/data_extraction_rules.xml',
    ).readAsStringSync();

    for (final domain in const ['root', 'file', 'database', 'sharedpref', 'external']) {
      expect(backupRules, contains('<exclude domain="$domain" path="." />'));
      expect(extractionRules, contains('<exclude domain="$domain" path="." />'));
    }
    expect(extractionRules, contains('<cloud-backup>'));
    expect(extractionRules, contains('<device-transfer>'));
  });

  test('Android release build enables Firebase plugins, R8/ProGuard, and clean client config', () {
    final settingsGradle = File('android/settings.gradle.kts').readAsStringSync();
    final appGradle = File('android/app/build.gradle.kts').readAsStringSync();
    final proguard = File('android/app/proguard-rules.pro').readAsStringSync();
    final googleServices = File('android/app/google-services.json').readAsStringSync();

    expect(
      settingsGradle,
      contains('id("org.jetbrains.kotlin.android") version "2.4.21" apply false'),
    );
    expect(appGradle, contains('id("com.google.gms.google-services")'));
    expect(appGradle, contains('id("com.google.firebase.crashlytics")'));
    expect(appGradle, contains('!leaf.endsWith("Classpath", ignoreCase = true)'));
    expect(appGradle, contains('Release signing requires android/key.properties.'));
    expect(appGradle, contains('Release builds require ADMOB_APP_ID_ANDROID.'));
    expect(appGradle, contains('isMinifyEnabled = true'));
    expect(appGradle, contains('isShrinkResources = true'));
    expect(appGradle, contains('"proguard-rules.pro"'));
    expect(proguard, contains('-keep class com.android.billingclient.**'));
    expect(proguard, contains('-keep class com.nltdstudio.vidkit.**'));
    expect(googleServices, contains('"com.nltdstudio.vidkit"'));
    expect(googleServices, isNot(contains('"com.example.video_downloader_app"')));
  });

  test('Android uses LGPL ffmpeg audio package and removes unused ic_launcher assets', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('ffmpeg_kit_flutter_new_audio:'));
    expect(pubspec, isNot(RegExp(r'^\s*ffmpeg_kit_flutter_new:', multiLine: true)));

    final staleIcons = Directory('android/app/src/main/res')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.uri.pathSegments.last == 'ic_launcher.png')
        .toList();
    expect(staleIcons, isEmpty);
  });
}
