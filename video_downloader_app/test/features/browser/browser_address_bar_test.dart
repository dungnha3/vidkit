import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/browser/browser_screen.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';

void main() {
  testWidgets('browser address bar follows locale, theme, and touch targets', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final scheme = ColorScheme.fromSeed(seedColor: Colors.orange);
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(colorScheme: scheme),
          home: Scaffold(
            body: BrowserAddressBarView(
              isStartPage: true,
              isEditingUrl: false,
              isAdBlockActiveForPage: false,
              blockedCount: 0,
              tabCount: 0,
              displayTitle: '',
              isLoading: false,
              urlController: controller,
              onBack: () {},
              onHome: () {},
              onAddressTap: () {},
              onUrlChanged: (_) {},
              onSubmitted: (_) {},
              onEditingComplete: () {},
              onShowTabs: () {},
              onShowMenu: () {},
            ),
          ),
        ),
      ),
    );

    tester.allWidgets.whereType<Semantics>().forEach((w) => print('Semantics found: '));
    expect(find.text('Enter URL or search...'), findsOneWidget);
    expect(find.bySemanticsLabel('Address and search'), findsOneWidget);
    expect(find.byTooltip('Open 0 tabs'), findsOneWidget);
    expect(find.byTooltip('Open browser menu'), findsOneWidget);
    expect(find.text('Tìm kiếm hoặc nhập địa chỉ web'), findsNothing);

    final toolbar = find.byWidgetPredicate(
      (widget) => widget is Container && widget.color == scheme.surface,
    );
    expect(tester.widget<Container>(toolbar).color, scheme.surface);
    expect(
      tester.getSize(find.byTooltip('Open 0 tabs')).height,
      greaterThanOrEqualTo(48),
    );
    expect(
      tester.getSize(find.byTooltip('Open browser menu')).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('loaded address bar keeps useful width and every action at 320dp',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var backTaps = 0;
      var homeTaps = 0;
      var tabTaps = 0;
      var menuTaps = 0;
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: BrowserAddressBarView(
                isStartPage: false,
                isEditingUrl: false,
                isAdBlockActiveForPage: true,
                blockedCount: 12,
                tabCount: 3,
                displayTitle: 'A long page title that should remain useful',
                isLoading: false,
                urlController: controller,
                onBack: () => backTaps++,
                onHome: () => homeTaps++,
                onAddressTap: () {},
                onUrlChanged: (_) {},
                onSubmitted: (_) {},
                onEditingComplete: () {},
                onShowTabs: () => tabTaps++,
                onShowMenu: () => menuTaps++,
              ),
            ),
          ),
        ),
      );

      expect(
        tester.getSize(find.bySemanticsLabel('Address and search')).width,
        greaterThanOrEqualTo(200),
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Back'));
      await tester.tap(find.byTooltip('Home'));
      await tester.tap(find.byTooltip('Open 3 tabs'));
      await tester.tap(find.byTooltip('Open browser menu'));

      expect((backTaps, homeTaps, tabTaps, menuTaps), (1, 1, 1, 1));
    },
  );

  testWidgets('address action can receive keyboard focus and activate', (
    tester,
  ) async {
    var addressTaps = 0;
    var tabTaps = 0;
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BrowserAddressBarView(
            isStartPage: true,
            isEditingUrl: false,
            isAdBlockActiveForPage: false,
            blockedCount: 0,
            tabCount: 1,
            displayTitle: '',
            isLoading: false,
            urlController: controller,
            onBack: () {},
            onHome: () {},
            onAddressTap: () => addressTaps++,
            onUrlChanged: (_) {},
            onSubmitted: (_) {},
            onEditingComplete: () {},
            onShowTabs: () => tabTaps++,
            onShowMenu: () {},
          ),
        ),
      ),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(addressTaps, 1);
    expect(tabTaps, 0);
  });
}



