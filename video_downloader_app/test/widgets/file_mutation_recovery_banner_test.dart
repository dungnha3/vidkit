import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/services/download_dao.dart';
import 'package:video_downloader_app/services/file_mutation_coordinator.dart';
import 'package:video_downloader_app/services/file_mutation_journal.dart';
import 'package:video_downloader_app/widgets/file_mutation_recovery_banner.dart';
import '../helpers/file_mutation_journal_fake.dart';
import '../helpers/pump_app.dart';

class _Dao extends DownloadDao {
  bool fail = true;
  @override
  Future<int> updateFilePath(String oldPath, String newPath) async {
    if (fail) throw StateError('unavailable');
    return 1;
  }
}

void main() {
  testWidgets(
    'Retry stays pending until metadata settles and cannot double-submit',
    (tester) async {
      final journal = MemoryFileMutationJournal();
      await journal.put(
        const FileMutationRecord(
          oldPath: 'private-source',
          kind: FileMutationKind.rename,
          requestedPath: 'destination',
          committed: true,
          newPath: 'destination',
        ),
      );
      final dao = _Dao();
      final finish = Completer<void>();
      var playlistWrites = 0;
      final coordinator = DefaultFileMutationCoordinator(
        dao: dao,
        journal: journal,
        updatePlaylists: (_, __) async {
          playlistWrites++;
          await finish.future;
        },
      );
      expect(await coordinator.recoverPending(), 1);
      await tester.pumpApp(
        const Scaffold(body: FileMutationRecoveryBanner()),
        locale: const Locale('en'),
        overrides: [
          fileMutationCoordinatorProvider.overrideWithValue(coordinator),
        ],
      );
      await tester.pumpAndSettle();
      expect(find.byType(MaterialBanner), findsOneWidget);
      expect(find.textContaining('private-source'), findsNothing);
      dao.fail = false;
      final submit = tester
          .widget<TextButton>(find.byType(TextButton))
          .onPressed!;
      submit();
      submit();
      await tester.pump();
      expect(playlistWrites, 1);
      expect(find.byType(MaterialBanner), findsOneWidget);
      expect(journal.records, isNotEmpty);
      finish.complete();
      await tester.pumpAndSettle();
      expect(journal.records, isEmpty);
      expect(find.byType(MaterialBanner), findsNothing);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(FileMutationRecoveryBanner)),
      );
      expect(container.read(downloadLibraryRevisionProvider), 1);
    },
  );
}
