import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/downloads/paste_and_download_screen.dart';
import 'package:video_downloader_app/features/downloads/widgets/quality_picker_sheet.dart';

import '../../helpers/pump_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('existing local input uses local callback and not download flow', (
    tester,
  ) async {
    final directory = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('local-route-'),
    ))!;
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}${Platform.pathSeparator}clip.mp4');
    await tester.runAsync(() => file.writeAsBytes([1, 2, 3]));
    var localCalls = 0;
    String? routedPath;

    await tester.pumpApp(
      PasteAndDownloadScreen(
        initialUrl: file.path,
        onLocalMedia: (context, routedFile) async {
          localCalls++;
          routedPath = routedFile.path;
        },
        fileExists: (_) async => true,
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(localCalls, 1);
    expect(routedPath, file.path);
    expect(find.byKey(const ValueKey('paste-url-field')), findsOneWidget);
  });

  testWidgets('missing local input gives visible recovery feedback', (
    tester,
  ) async {
    final directory = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('local-route-'),
    ))!;
    addTearDown(() => directory.delete(recursive: true));
    final missing = File(
      '${directory.path}${Platform.pathSeparator}missing.mp4',
    );

    await tester.pumpApp(
      PasteAndDownloadScreen(
        initialUrl: missing.path,
        fileExists: (_) async => false,
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(
      find.text('The downloaded video file could not be found.'),
      findsOneWidget,
    );
    expect(find.byType(QualityPickerSheet), findsNothing);
  });
}
