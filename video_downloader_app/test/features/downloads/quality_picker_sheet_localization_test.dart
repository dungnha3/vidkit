import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/downloads/widgets/quality_picker_sheet.dart';
import 'package:video_downloader_app/models/extract_format.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';

import 'package:video_downloader_app/theme/app_theme.dart';

import '../../helpers/pump_app.dart';


class _MockSubscriptionNotifier extends SubscriptionNotifier {
  @override
  SubscriptionState build() => const SubscriptionState(isEntitlementLoaded: true);
}

void main() {
  testWidgets('download options use the active locale', (tester) async {
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpApp(
      Theme(
        data: AppTheme.light,
        child: const Scaffold(
          body: QualityPickerSheet(
            formats: [
              ExtractFormat(
                quality: '1080p',
                ext: 'mp4',
                url: 'https://cdn.example/video.mp4',
                size: 24,
              ),
            ],
            videoTitle: 'Sample video',
            siteName: 'Example',
          ),
        ),
      ),
      overrides: [subscriptionProvider.overrideWith(_MockSubscriptionNotifier.new)],
      locale: const Locale('en'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Choose quality'), findsOneWidget);
    expect(find.text('Audio (MP3)'), findsOneWidget);
    expect(find.text('Download'), findsOneWidget);
    expect(find.textContaining('Tùy chọn'), findsNothing);
    expect(find.textContaining('Âm thanh'), findsNothing);

    final option = tester.widget<Material>(
      find.byKey(const ValueKey('quality-option-video-0')),
    );
    expect(option.color, Colors.white);
  });

  testWidgets('quality choices reflow at 320dp with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpApp(
      Theme(
        data: AppTheme.light,
        child: const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: QualityPickerSheet(
              formats: [
                ExtractFormat(
                  quality: '2160p Ultra HD',
                  ext: 'mp4',
                  url: 'https://cdn.example/video.mp4',
                  size: 240,
                ),
              ],
              videoTitle: 'A long sample video title for narrow layouts',
              siteName: 'Example video source',
            ),
          ),
        ),
      ),
      overrides: [subscriptionProvider.overrideWith(_MockSubscriptionNotifier.new)],
      locale: const Locale('en'),
    );
    await tester.pumpAndSettle();

    final playAction = find.text('Play', skipOffstage: false);
    final downloadAction = find.text('Download', skipOffstage: false);
    expect(playAction, findsOneWidget);
    expect(downloadAction, findsOneWidget);
    await tester.ensureVisible(downloadAction);
    await tester.pumpAndSettle();
    expect(downloadAction, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('unknown stream quality conservatively requires Pro access', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpApp(
      Theme(
        data: AppTheme.light,
        child: const Scaffold(
          body: QualityPickerSheet(
            formats: [
              ExtractFormat(
                quality: 'unknown',
                ext: 'mp4',
                url: 'https://cdn.example/unknown_stream.mp4',
              ),
            ],
            videoTitle: 'Unprobed media stream',
            siteName: 'Example',
          ),
        ),
      ),
      overrides: [subscriptionProvider.overrideWith(_MockSubscriptionNotifier.new)],
      locale: const Locale('en'),
    );
    await tester.pumpAndSettle();

    // PRO badge and requires-access notice should appear for conservatively gated unknown stream
    expect(find.text('PRO'), findsOneWidget);
    expect(
      find.textContaining('Requires Pro or one-video claim'),
      findsOneWidget,
    );
  });

  testWidgets('QualityPickerSheet requires Pro when URL suggests 1080p but format is unprobed', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpApp(
      Theme(
        data: AppTheme.light,
        child: const Scaffold(
          body: QualityPickerSheet(
            formats: [
              ExtractFormat(
                quality: '1080p',
                isAuthoritative: false,
                displayHint: '1080p',
                ext: 'mp4',
                url: 'https://cdn.example/video_1080p.mp4',
              ),
            ],
            videoTitle: 'Sample intercepted stream',
            siteName: 'Example',
          ),
        ),
      ),
      overrides: [subscriptionProvider.overrideWith(_MockSubscriptionNotifier.new)],
      locale: const Locale('en'),
    );
    await tester.pumpAndSettle();

    expect(find.text('1080p (MP4)'), findsOneWidget);
    expect(find.text('PRO'), findsOneWidget);
    expect(
      find.textContaining('Requires Pro or one-video claim'),
      findsOneWidget,
    );
  });
}
