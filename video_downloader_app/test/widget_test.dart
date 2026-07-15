import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_downloader_app/main.dart';

void main() {
  testWidgets('App builds and shows bottom navigation', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: VideoDowloadApp()));
    expect(find.text('Browser'), findsOneWidget);
    expect(find.text('Downloads'), findsOneWidget);
    expect(find.text('Files'), findsOneWidget);
  });
}
