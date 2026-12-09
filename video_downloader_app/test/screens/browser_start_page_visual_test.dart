import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/browser_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

void main() {
  Future<void> pumpStartPageSection(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: child,
          ),
        ),
      ),
    );
  }

  testWidgets('quick links use the approved four-column rounded icon grid', (
    tester,
  ) async {
    await pumpStartPageSection(
      tester,
      BrowserQuickLinksSection(onOpenUrl: (_) {}),
    );

    final tile = tester.widget<GestureDetector>(
      find.byKey(const ValueKey('browser-quick-link-Facebook')),
    );
    expect(tile.onTap, isNotNull);
    expect(tester.getSize(find.text('Facebook')).height, greaterThan(0));
    expect(
      tester.getTopLeft(find.text('Facebook')).dx,
      lessThan(tester.getTopLeft(find.text('TikTok')).dx),
    );
    expect(
      tester.getTopLeft(find.text('TikTok')).dx,
      lessThan(tester.getTopLeft(find.text('Instagram')).dx),
    );
    expect(
      tester.getTopLeft(find.text('Instagram')).dx,
      lessThan(tester.getTopLeft(find.text('X (Twitter)')).dx),
    );
  });

  testWidgets('browser tools use compact navy action cards', (tester) async {
    await pumpStartPageSection(
      tester,
      BrowserToolsSection(
        onBrowse: () {},
        onPasteLink: () {},
        onDownloadAudio: () {},
      ),
    );

    final card = tester.widget<Material>(
      find.byKey(const ValueKey('browser-tool-0')),
    );
    expect(card.color, VidKitColors.navy);
    expect(find.byKey(const ValueKey('browser-tool-2')), findsOneWidget);
  });
}
