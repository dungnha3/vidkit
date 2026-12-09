import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/widgets/feature_guide_dialog.dart';
import 'package:video_downloader_app/widgets/feature_guides_data.dart';
import 'package:video_downloader_app/theme/app_theme.dart';
import '../helpers/pump_app.dart';

void main() {
  group('FeatureGuideDialog Widget Tests', () {
    testWidgets('guide catalog uses the active locale for every guide', (
      tester,
    ) async {
      await tester.pumpApp(
        Builder(
          builder: (context) {
            final guides = FeatureGuidesData.allGuides(
              AppLocalizations.of(context)!,
            );
            return Column(
              children: guides.map((guide) => Text(guide.title)).toList(),
            );
          },
        ),
        locale: const Locale('en'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Browse and download'), findsOneWidget);
      expect(find.text('Paste a shared link'), findsOneWidget);
      expect(find.textContaining('Cách '), findsNothing);
    });

    testWidgets('advances through the localized browser guide', (tester) async {
      await tester.pumpApp(
        Builder(
          builder: (context) => FeatureGuideDialog(
            guideSet: FeatureGuidesData.browseDownloadGuide(
              AppLocalizations.of(context)!,
            ),
          ),
        ),
        locale: const Locale('vi'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mở trang có video'), findsOneWidget);
      expect(find.text('Tiếp theo'), findsOneWidget);

      await tester.tap(find.text('Tiếp theo'));
      await tester.pumpAndSettle();

      expect(find.text('Để VidKit phát hiện nội dung'), findsOneWidget);
    });

    testWidgets('closes dialog when Close icon is tapped', (tester) async {
      // Arrange
      await tester.pumpApp(
        Builder(
          builder: (context) {
            final guideSet = FeatureGuidesData.vaultGuide(
              AppLocalizations.of(context)!,
            );
            return ElevatedButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => FeatureGuideDialog(guideSet: guideSet),
              ),
              child: const Text('Open'),
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      // Open Dialog
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byType(FeatureGuideDialog), findsOneWidget);

      // Act: Tap close icon
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      // Assert Dialog closed
      expect(find.byType(FeatureGuideDialog), findsNothing);
    });

    testWidgets('fits a compact viewport with enlarged guide text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const guide = FeatureGuideSet(
        id: 'compact-guide',
        title: 'A guide title that needs room to wrap clearly',
        subtitle: 'Guide subtitle',
        icon: Icons.help_outline,
        steps: [
          GuideStep(
            stepNumber: 1,
            title: 'A clear step title',
            description:
                'A longer explanation that remains readable when text is enlarged.',
            iconType: 'help',
            mockupWidget: ColoredBox(color: Colors.transparent),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(2)),
            child: FeatureGuideDialog(guideSet: guide),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final surface = find.byKey(const Key('feature-guide-surface'));
      expect(tester.getSize(surface).height, lessThanOrEqualTo(352));
      expect(
        find.text('A guide title that needs room to wrap clearly'),
        findsOneWidget,
      );
      expect(find.widgetWithText(FilledButton, 'Done'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
