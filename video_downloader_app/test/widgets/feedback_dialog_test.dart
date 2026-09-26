import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/theme/app_theme.dart';
import 'package:video_downloader_app/widgets/feedback_dialog.dart';

void main() {
  Future<void> pumpDialog(
    WidgetTester tester, {
    required Future<bool> Function(Uri uri) launchEmail,
  }) async {
    tester.view.physicalSize = const Size(640, 1200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.dark,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: FilledButton(
                  onPressed: () =>
                      FeedbackDialog.show(context, launchEmail: launchEmail),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'opens a localized support-email draft and closes only after launch',
    (tester) async {
      Uri? launchedUri;
      await pumpDialog(
        tester,
        launchEmail: (uri) async {
          launchedUri = uri;
          return true;
        },
      );

      expect(find.text('Feedback'), findsOneWidget);
      expect(find.text('Gửi phản hồi'), findsNothing);
      final dialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
      expect(dialog.shape, isA<RoundedRectangleBorder>());
      final shape = dialog.shape! as RoundedRectangleBorder;
      expect(
        shape.borderRadius.resolve(TextDirection.ltr).topLeft.x,
        UiRadius.large,
      );
      expect(find.byTooltip('Close'), findsOneWidget);
      final issueCard = tester.widget<Material>(
        find.byKey(const Key('feedback-option-0')),
      );
      final issueShape = issueCard.shape! as RoundedRectangleBorder;
      expect(
        issueShape.borderRadius.resolve(TextDirection.ltr).topLeft.x,
        UiRadius.card,
      );
      expect(issueShape.side, isNot(BorderSide.none));
      final primaryAction = tester.widget<SizedBox>(
        find.byKey(const Key('feedback-primary-action')),
      );
      expect(primaryAction.width, double.infinity);
      expect(primaryAction.height, 52);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Video download button or link not found'));
      await tester.enterText(
        find.byType(TextField),
        'The download action never appears.',
      );
      await tester.ensureVisible(find.text('Continue in email'));
      await tester.tap(find.text('Continue in email'));
      await tester.pumpAndSettle();

      expect(find.byType(FeedbackDialog), findsNothing);
      expect(launchedUri?.scheme, 'mailto');
      expect(launchedUri?.path, 'support@nltdstudio.com');
      expect(launchedUri?.queryParameters['subject'], 'VidKit feedback');
      expect(
        launchedUri?.queryParameters['body'],
        contains('Video download button or link not found'),
      );
      expect(
        launchedUri?.queryParameters['body'],
        contains('The download action never appears.'),
      );
    },
  );

  testWidgets('keeps the draft and presents retry feedback when launch fails', (
    tester,
  ) async {
    var launchCalls = 0;
    await pumpDialog(
      tester,
      launchEmail: (_) async {
        launchCalls++;
        return false;
      },
    );

    await tester.enterText(
      find.byType(TextField),
      'Please improve this workflow.',
    );
    await tester.pump();
    await tester.ensureVisible(find.text('Continue in email'));
    await tester.tap(find.text('Continue in email'));
    await tester.pumpAndSettle();

    expect(launchCalls, 1);
    expect(find.byType(FeedbackDialog), findsOneWidget);
    expect(
      find.text('Could not open your email app. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Please improve this workflow.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
