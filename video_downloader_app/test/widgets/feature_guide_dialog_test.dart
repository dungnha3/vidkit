import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/widgets/feature_guide_dialog.dart';
import 'package:video_downloader_app/widgets/feature_guides_data.dart';
import '../helpers/pump_app.dart';

void main() {
  group('FeatureGuideDialog Widget Tests', () {
    testWidgets('renders first slide correctly and advances on Next button tap', (tester) async {
      final guideSet = FeatureGuidesData.browserGuide;

      // Arrange
      await tester.pumpApp(
        FeatureGuideDialog(guideSet: guideSet),
      );
      await tester.pumpAndSettle();

      // Assert initial step 1
      expect(find.text(guideSet.steps.first.title), findsOneWidget);
      expect(find.text('TIẾP THEO'), findsOneWidget);

      // Act: Tap TIẾP THEO button
      await tester.tap(find.text('TIẾP THEO'));
      await tester.pumpAndSettle();

      // Assert step 2
      expect(find.text(guideSet.steps[1].title), findsOneWidget);
    });

    testWidgets('closes dialog when Close icon is tapped', (tester) async {
      final guideSet = FeatureGuidesData.vaultGuide;

      // Arrange
      await tester.pumpApp(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => showDialog(
              context: context,
              builder: (_) => FeatureGuideDialog(guideSet: guideSet),
            ),
            child: const Text('Open'),
          ),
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
  });
}
