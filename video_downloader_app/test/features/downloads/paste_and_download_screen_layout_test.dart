import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/downloads/paste_and_download_screen.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('link entry remains usable at narrow enlarged-text layout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpApp(
      Theme(
        data: AppTheme.light,
        child: const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: PasteAndDownloadScreen(
            initialUrl: '/file-that-does-not-exist.mp4',
          ),
        ),
      ),
      locale: const Locale('en'),
    );
    await tester.pump();

    expect(find.text('Preview and find video'), findsOneWidget);
    expect(find.byTooltip('Paste from clipboard'), findsOneWidget);
    expect(find.byTooltip('Choose a video from this device'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('link entry uses the approved canvas and primary action', (
    tester,
  ) async {
    await tester.pumpApp(
      Theme(data: AppTheme.light, child: const PasteAndDownloadScreen()),
      locale: const Locale('en'),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey('paste-url-field')), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.byKey(const ValueKey('paste-resolve-button')),
    );
    expect(button.style?.minimumSize?.resolve({}), const Size.fromHeight(56));
  });
}
