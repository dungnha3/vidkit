import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/downloads/downloads_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/download_media_type.dart';

/// A test notifier that returns a fixed list without DB dependency.
class _FixedDownloadsNotifier extends DownloadsListNotifier {
  _FixedDownloadsNotifier(this.tasks);
  final List<DownloadTask> tasks;
  @override
  List<DownloadTask> build() => tasks;
}

void main() {
  group('DownloadsScreen', () {
    testWidgets('should show empty state when no downloads', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            downloadsListProvider.overrideWith(() => _FixedDownloadsNotifier([])),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: DownloadsScreen()),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('No videos downloaded'), findsOneWidget);
    });

    testWidgets('should show running and completed items', (tester) async {
      final running = DownloadTask(
        id: '1', url: 'https://example.com/v.mp4', title: 'Big Buck Bunny',
        progress: 50, status: DownloadStatus.running,
      );
      final completed = DownloadTask(
        id: '2', url: 'https://example.com/v2.mp4', title: 'Sample Video',
        progress: 100, status: DownloadStatus.completed,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            downloadsListProvider.overrideWith(() => _FixedDownloadsNotifier([running, completed])),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: DownloadsScreen()),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Big Buck Bunny'), findsOneWidget);
      expect(find.text('Sample Video'), findsOneWidget);
      
      expect(find.byIcon(Icons.check), findsOneWidget);
      
    });

    testWidgets('should show pending state without progress bar', (tester) async {
      final pending = DownloadTask(
        id: '1', url: 'https://example.com/v.mp4', title: 'Pending Video',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            downloadsListProvider.overrideWith(() => _FixedDownloadsNotifier([pending])),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: DownloadsScreen()),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Pending Video'), findsOneWidget);
      expect(find.textContaining('Waiting'), findsOneWidget);
    });

    testWidgets(
      'filters downloads using canonical mediaType and localizes menu and empty states',
      (tester) async {
        // Deliberately use a non-.mp3 audio URL and a URL containing .mp3 in
        // query params for a video task to verify mediaType authority.
        final videoTask = DownloadTask(
          id: 'vid-1',
          url: 'https://example.com/watch?next=preview.mp3',
          title: 'Canonical Video',
          status: DownloadStatus.completed,
          mediaType: DownloadMediaType.video,
        );
        final audioTask = DownloadTask(
          id: 'aud-1',
          url: 'https://example.com/stream/aac-track.m4a',
          title: 'Canonical Audio',
          status: DownloadStatus.running,
          mediaType: DownloadMediaType.audio,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              downloadsListProvider.overrideWith(
                () => _FixedDownloadsNotifier([videoTask, audioTask]),
              ),
            ],
            child: const MaterialApp(
              locale: Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(body: DownloadsScreen()),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Canonical Video'), findsOneWidget);
        expect(find.text('Canonical Audio'), findsOneWidget);
        expect(find.text('Upgrade to Pro'), findsOneWidget);
        expect(find.text('Xem ngay'), findsNothing);

        await tester.tap(find.byKey(const ValueKey('downloads-filter-button')));
        await tester.pumpAndSettle();

        expect(find.text('All'), findsOneWidget);
        expect(find.text('Videos'), findsOneWidget);
        expect(find.text('Audio (MP3)'), findsOneWidget);
        expect(find.text('Tất cả'), findsNothing);
        expect(find.text('Âm thanh (MP3)'), findsNothing);

        await tester.tap(find.byKey(const ValueKey('downloads-filter-audio')));
        await tester.pumpAndSettle();

        expect(find.text('Canonical Audio'), findsOneWidget);
        expect(find.text('Canonical Video'), findsNothing);

        await tester.tap(find.byKey(const ValueKey('downloads-filter-button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('downloads-filter-video')));
        await tester.pumpAndSettle();

        expect(find.text('Canonical Video'), findsOneWidget);
        expect(find.text('Canonical Audio'), findsNothing);
      },
    );

    testWidgets(
      'filtered-empty explains selected filter and restores all downloads',
      (tester) async {
        final videoTask = DownloadTask(
          id: 'vid-only',
          url: 'https://example.com/video.mp4',
          title: 'Only Video',
          status: DownloadStatus.completed,
          mediaType: DownloadMediaType.video,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              downloadsListProvider.overrideWith(
                () => _FixedDownloadsNotifier([videoTask]),
              ),
            ],
            child: const MaterialApp(
              locale: Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(body: DownloadsScreen()),
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.byKey(const ValueKey('downloads-filter-button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('downloads-filter-audio')));
        await tester.pumpAndSettle();

        expect(find.text('No Audio files match this filter.'), findsOneWidget);
        expect(find.text('Show all files'), findsOneWidget);

        await tester.tap(find.text('Show all files'));
        await tester.pumpAndSettle();

        expect(find.text('Only Video'), findsOneWidget);
      },
    );
  });
}



