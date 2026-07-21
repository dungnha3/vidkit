import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/core/providers/theme_provider.dart';
import 'package:video_downloader_app/features/browser/providers/browser_providers.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/settings/providers/settings_providers.dart';
import 'package:video_downloader_app/features/downloads/downloads_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';

/// A test notifier that returns a fixed list without DB dependency.
class _FixedDownloadsNotifier extends DownloadsListNotifier {
  _FixedDownloadsNotifier(this.tasks);
  final List<DownloadTask> tasks;
  @override
  List<DownloadTask> build() => tasks;
}

void main() {
  setUpAll(() {
    dotenv.testLoad(fileInput: '''
ADMOB_BANNER_UNIT_ID=ca-app-pub-3940256099942544/6300978111
ADMOB_INTERSTITIAL_UNIT_ID=ca-app-pub-3940256099942544/1033173712
ADMOB_REWARDED_UNIT_ID=ca-app-pub-3940256099942544/5224354917
''');
  });

  group('DownloadsScreen', () {
    testWidgets('should show empty state when no downloads', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            downloadsListProvider.overrideWith(() => _FixedDownloadsNotifier([])),
          ],
          child: const MaterialApp(
            locale: Locale('vi'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: DownloadsScreen()),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Chưa có video nào'), findsOneWidget);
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
            locale: Locale('vi'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: DownloadsScreen()),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Big Buck Bunny'), findsOneWidget);
      expect(find.text('Sample Video'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNWidgets(2));
      expect(find.byIcon(Icons.check_circle), findsOneWidget); // BouncyCheckmark
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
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
            locale: Locale('vi'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: DownloadsScreen()),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Pending Video'), findsOneWidget);
      expect(find.byIcon(Icons.schedule), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });
  });
}
