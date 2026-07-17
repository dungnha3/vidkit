import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/services/batch_grabber.dart';
import 'package:video_downloader_app/widgets/batch_download_sheet.dart';

void main() {
  const items = [
    MediaItem(url: 'https://example.com/a.mp4', type: MediaType.video),
    MediaItem(url: 'https://example.com/b.mp3', type: MediaType.audio),
    MediaItem(url: 'https://example.com/c.jpg', type: MediaType.image),
  ];

  Future<void> pumpSheet(
    WidgetTester tester, {
    List<MediaItem> sheetItems = items,
    void Function(List<MediaItem>)? onDownload,
  }) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: BatchDownloadSheet(
          items: sheetItems,
          onDownload: onDownload ?? (_) {},
        ),
      ),
    ));
  }

  group('BatchDownloadSheet', () {
    testWidgets('shows item count and file names', (tester) async {
      await pumpSheet(tester);
      expect(find.text('Found 3 media'), findsOneWidget);
      expect(find.text('a.mp4'), findsOneWidget);
      expect(find.text('b.mp3'), findsOneWidget);
      expect(find.text('c.jpg'), findsOneWidget);
    });

    testWidgets('download button disabled until selection', (tester) async {
      await pumpSheet(tester);
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
    });

    testWidgets('select all checks every checkbox and enables download', (tester) async {
      await pumpSheet(tester);
      await tester.tap(find.text('Select all'));
      await tester.pump();

      final checkboxes = tester.widgetList<Checkbox>(find.byType(Checkbox));
      expect(checkboxes.every((c) => c.value == true), isTrue);
      expect(find.text('Download (3)'), findsOneWidget);
    });

    testWidgets('tapping item toggles selection and download returns it', (tester) async {
      List<MediaItem>? downloaded;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showModalBottomSheet(
                context: context,
                builder: (_) => BatchDownloadSheet(
                  items: items,
                  onDownload: (sel) => downloaded = sel,
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('a.mp4'));
      await tester.pump();
      await tester.tap(find.text('Download (1)'));
      await tester.pumpAndSettle();

      expect(downloaded, isNotNull);
      expect(downloaded!.single.url, 'https://example.com/a.mp4');
    });

    testWidgets('empty list shows empty state', (tester) async {
      await pumpSheet(tester, sheetItems: const []);
      expect(find.text('No media found on this page'), findsOneWidget);
    });
  });
}
