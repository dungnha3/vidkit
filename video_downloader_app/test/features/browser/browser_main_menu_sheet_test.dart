import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/browser_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

void main() {
  testWidgets('browser menu localizes, scales, and routes every action', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final calls = <String>[];
    final scheme = ColorScheme.fromSeed(seedColor: Colors.indigo);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(colorScheme: scheme),
          home: Scaffold(
            body: BrowserMainMenuSheet(
              onHistory: () => calls.add('history'),
              onAddBookmark: () => calls.add('add-bookmark'),
              onManageBookmarks: () => calls.add('bookmarks'),
              onDownloadSettings: () => calls.add('settings'),
              onUserGuide: () => calls.add('guide'),
              onHelpAndLegal: () => calls.add('legal'),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Add bookmark'), findsOneWidget);
    expect(find.text('Manage bookmarks'), findsOneWidget);
    expect(find.text('Download & storage settings'), findsOneWidget);
    expect(find.text('User guide'), findsOneWidget);
    expect(find.text('Help & Legal'), findsOneWidget);
    expect(find.text('Lịch sử'), findsNothing);
    final sheet = tester.widget<Material>(
      find
          .ancestor(of: find.text('History'), matching: find.byType(Material))
          .first,
    );
    final shape = sheet.shape! as RoundedRectangleBorder;
    expect(
      shape.borderRadius.resolve(TextDirection.ltr).topLeft.x,
      UiRadius.overlay,
    );

    for (final label in const [
      'History',
      'Add bookmark',
      'Manage bookmarks',
      'Download & storage settings',
      'User guide',
      'Help & Legal',
    ]) {
      final action = find.bySemanticsLabel(label);
      await tester.ensureVisible(action);
      await tester.tap(action);
    }

    expect(calls, const [
      'history',
      'add-bookmark',
      'bookmarks',
      'settings',
      'guide',
      'legal',
    ]);
    expect(tester.takeException(), isNull);
  });
}
