import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:video_downloader_app/core/security/network_destination_policy.dart';
import 'package:video_downloader_app/features/downloads/paste_and_download_screen.dart';
import 'package:video_downloader_app/features/downloads/paste_link_controller.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('PBUX-058 entry resolution', () {
    testWidgets('shows pending state and cancel invalidates delayed validation', (
      tester,
    ) async {
      final validation = Completer<Uri>();

      await tester.pumpApp(
        PasteAndDownloadScreen(
          initialUrl: 'https://example.com/post/1',
          validateDestination: (_) => validation.future,
        ),
        locale: const Locale('en'),
      );
      await tester.pump();

      expect(find.text('Opening preview…'), findsOneWidget);
      expect(find.byType(InAppWebView), findsNothing);

      await tester.tap(find.text('Cancel'));
      await tester.pump();
      validation.complete(Uri.parse('https://example.com/post/1'));
      await tester.pump();

      expect(find.text('Opening preview…'), findsNothing);
      expect(find.byType(InAppWebView), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('retains failed URL and retries with localized network feedback', (
      tester,
    ) async {
      var attempts = 0;
      final retryValidation = Completer<Uri>();

      await tester.pumpApp(
        PasteAndDownloadScreen(
          initialUrl: 'https://offline.example/post/1',
          validateDestination: (_) {
            attempts++;
            if (attempts == 1) {
              return Future<Uri>.error(
                const NetworkDestinationException(
                  'offline',
                  kind: NetworkDestinationFailure.unavailable,
                ),
              );
            }
            return retryValidation.future;
          },
        ),
        locale: const Locale('en'),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('The destination could not be reached. Check your connection and retry.'), findsOneWidget);
      expect(find.text('https://offline.example/post/1'), findsNWidgets(2));
      expect(attempts, 1);

      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(attempts, 2);
      expect(find.text('Opening preview…'), findsOneWidget);
      retryValidation.complete(Uri.parse('https://offline.example/post/1'));
    });
  });

  group('PBUX-059 page ownership', () {
    test('late callbacks from a superseded page cannot publish', () {
      final controller = PasteLinkController();
      final pageA = controller.beginPage('https://example.com/a');
      controller.pageLoaded(
        session: pageA,
        pageUrl: 'https://example.com/a',
        title: 'A',
      );
      final pageB = controller.beginPage('https://example.com/b');

      controller
        ..pageLoaded(session: pageA, pageUrl: 'https://example.com/a', title: 'late A')
        ..addMediaUrl(
          'https://cdn.example.com/a.mp4',
          session: pageA,
          pageUrl: 'https://example.com/a',
          contentType: 'video/mp4',
        )
        ..fail(
          null,
          session: pageA,
          pageUrl: 'https://example.com/a',
          message: 'late A error',
        );

      expect(controller.owns(session: pageB, pageUrl: 'https://example.com/b'), isTrue);
      expect(controller.value.pageUrl, 'https://example.com/b');
      expect(controller.value.title, isNull);
      expect(controller.value.mediaUrls, isEmpty);
      expect(controller.value.errorMessage, isNull);

      controller.addMediaUrl(
        'https://cdn.example.com/b.mp4',
        session: pageB,
        pageUrl: 'https://example.com/b',
        contentType: 'video/mp4',
      );
      expect(controller.formats.single.replayHeaders, {
        'Referer': 'https://example.com',
      });
    });

    test('invalidate rejects every outstanding session', () {
      final controller = PasteLinkController();
      final session = controller.beginPage('https://example.com/post');
      controller.invalidate();

      expect(controller.owns(session: session, pageUrl: 'https://example.com/post'), isFalse);
      controller.pageLoaded(
        session: session,
        pageUrl: 'https://example.com/post',
        title: 'late',
      );
      expect(controller.value.status, PasteLinkStatus.initial);
      expect(controller.value.title, isNull);
    });
  });
}
