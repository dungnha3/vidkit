import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/theme/app_theme.dart';
import 'package:video_downloader_app/widgets/transient_notice.dart';

void main() {
  testWidgets('notice remains readable and actionable at 200% text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(720, 520);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var actions = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                child: VidKitTransientNotice(
                  message: 'Saved to Library',
                  icon: Icons.check_circle,
                  iconColor: VidKitColors.success,
                  actions: Wrap(
                    spacing: UiSpacing.compact,
                    children: [
                      TextButton(
                        onPressed: () => actions++,
                        child: const Text('Play'),
                      ),
                      TextButton(
                        onPressed: () => actions++,
                        child: const Text('Share'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Saved to Library'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(tester.takeException(), isNull);

    for (final label in ['Play', 'Share']) {
      final action = find.widgetWithText(TextButton, label);
      expect(action, findsOneWidget);
      expect(tester.getRect(action).height, greaterThanOrEqualTo(48));
      await tester.tap(action);
    }
    expect(actions, 2);
  });
}
