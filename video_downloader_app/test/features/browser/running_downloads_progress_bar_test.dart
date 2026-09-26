import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/widgets/running_downloads_progress_bar.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';

class _FixedDownloadsNotifier extends DownloadsListNotifier {
  _FixedDownloadsNotifier(this.tasks);

  final List<DownloadTask> tasks;

  @override
  List<DownloadTask> build() => tasks;
}

void main() {
  testWidgets(
    'reports localized aggregate progress and follows the active theme',
    (tester) async {
      final running = DownloadTask(
        id: 'running',
        url: 'https://example.com/running.mp4',
        title: 'Running',
        progress: 25,
        status: DownloadStatus.running,
      );
      final starting = DownloadTask(
        id: 'starting',
        url: 'https://example.com/starting.mp4',
        title: 'Starting',
        progress: 75,
        status: DownloadStatus.starting,
      );
      final completed = DownloadTask(
        id: 'completed',
        url: 'https://example.com/completed.mp4',
        title: 'Completed',
        progress: 100,
        status: DownloadStatus.completed,
      );
      addTearDown(() {
        for (final task in [running, starting, completed]) {
          task.progress.dispose();
          task.status.dispose();
          task.speed.dispose();
          task.bytesReceived.dispose();
          task.totalBytes.dispose();
        }
      });
      const primary = Color(0xFF00695C);
      const track = Color(0xFFDCE5E2);
      final semantics = tester.ensureSemantics();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            downloadsListProvider.overrideWith(
              () => _FixedDownloadsNotifier([running, starting, completed]),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(
                seedColor: primary,
              ).copyWith(primary: primary, surfaceContainerHighest: track),
            ),
            home: const Scaffold(body: RunningDownloadsProgressBar()),
          ),
        ),
      );
      await tester.pump();

      var indicator = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(indicator.value, 0.5);
      expect(indicator.valueColor?.value, primary);
      expect(indicator.backgroundColor, track);
      expect(
        tester.getSize(find.byType(LinearProgressIndicator)).height,
        greaterThanOrEqualTo(4),
      );
      expect(find.bySemanticsLabel('2 downloads in progress'), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(LinearProgressIndicator)).value,
        '50%',
      );

      running.progress.value = 100;
      await tester.pump();

      indicator = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(indicator.value, 0.875);
      expect(
        tester.getSemantics(find.byType(LinearProgressIndicator)).value,
        '88%',
      );
      semantics.dispose();
    },
  );

  testWidgets('clamps out-of-range progress before rendering', (tester) async {
    final running = DownloadTask(
      id: 'running',
      url: 'https://example.com/running.mp4',
      title: 'Running',
      progress: 150,
      status: DownloadStatus.running,
    );
    addTearDown(() {
      running.progress.dispose();
      running.status.dispose();
      running.speed.dispose();
      running.bytesReceived.dispose();
      running.totalBytes.dispose();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          downloadsListProvider.overrideWith(
            () => _FixedDownloadsNotifier([running]),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: RunningDownloadsProgressBar()),
        ),
      ),
    );
    await tester.pump();

    final indicator = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(indicator.value, 1);
    expect(tester.takeException(), isNull);
  });
}
