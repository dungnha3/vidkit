import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/social_features_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('typed sharing reports a missing canonical file', () async {
    final service = SocialFeaturesService.forTesting();
    final result = await service.shareVideo('/missing/video.mp4');
    expect(result.status, ShareActionStatus.missing);
  });

  test('typed sharing awaits injected writer and preserves success result', () async {
    final directory = await Directory.systemTemp.createTemp('sharing-');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}${Platform.pathSeparator}clip.mp4');
    await file.writeAsBytes([1]);
    var calls = 0;
    final service = SocialFeaturesService.forTesting(
      shareWriter: (files, {text}) async {
        calls++;
        expect(files.single.path, file.path);
        return ShareResultStatus.success;
      },
    );

    final result = await service.shareVideo(file.path);
    expect(result.status, ShareActionStatus.success);
    expect(calls, 1);
  });

  test('named app attempts target then falls back to generic share', () async {
    final directory = await Directory.systemTemp.createTemp('sharing-');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}${Platform.pathSeparator}clip.mp4');
    await file.writeAsBytes([1]);
    String? target;
    var fallbackCalls = 0;
    final service = SocialFeaturesService.forTesting(
      targetShareWriter: (path, packageName) async {
        target = packageName;
        return false;
      },
      shareWriter: (_, {text}) async {
        fallbackCalls++;
        return ShareResultStatus.success;
      },
    );

    final result = await service.shareToWhatsApp(file.path);
    expect(result.status, ShareActionStatus.success);
    expect(target, 'com.whatsapp');
    expect(fallbackCalls, 1);
  });

  testWidgets('share sheet keeps the operation open until Copy Link completes', (
    tester,
  ) async {
    final pending = Completer<ShareActionResult>();
    String? copied;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                builder: (_) => ShareBottomSheet(
                  filePath: '/library/clip.mp4',
                  title: 'clip.mp4',
                  onCopyLink: () async {
                    copied = '/library/clip.mp4';
                    return pending.future;
                  },
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copy link'));
    await tester.pump();

    expect(copied, '/library/clip.mp4');
    expect(find.byType(ShareBottomSheet), findsOneWidget);

    pending.complete(const ShareActionResult.success());
    await tester.pumpAndSettle();
    expect(find.byType(ShareBottomSheet), findsNothing);
  });

  testWidgets('share failure stays retryable and shows feedback', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                builder: (_) => ShareBottomSheet(
                  filePath: '/library/clip.mp4',
                  title: 'clip.mp4',
                  onShare: () async =>
                      ShareActionResult.failure(StateError('cancelled')),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();

    expect(find.byType(ShareBottomSheet), findsOneWidget);
    expect(find.text('Sharing failed. Try again.'), findsOneWidget);
  });
}
