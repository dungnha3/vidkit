import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/main.dart' as app;
import 'package:video_downloader_app/providers/app_providers.dart';

void main() {
  testWidgets('Full flow: Detect media, open quality picker', (tester) async {
    // Khởi chạy ứng dụng
    app.main();
    await tester.pumpAndSettle();

    // Lấy container của app
    final element = tester.element(find.byType(MaterialApp));
    final container = ProviderScope.containerOf(element);

    // 1. Xác minh trạng thái ban đầu
    expect(find.byType(FloatingActionButton), findsNothing,
        reason: 'FAB should not be visible initially');

    // 2. Thay đổi state để giả lập việc phát hiện media
    // Trong integration test, chúng ta có thể tương tác trực tiếp với provider
    // để mô phỏng các sự kiện khó tái tạo (như network request).
    final notifier = container.read(detectedMediaProvider.notifier);
    notifier.add('https://test-videos.co.uk/vids/bigbuckbunny/mp4/h264/360/Big_Buck_Bunny_360_10s_1MB.mp4');

    // Chờ UI rebuild sau khi state thay đổi
    await tester.pumpAndSettle();

    // 3. Xác minh FAB đã xuất hiện
    final fab = find.byType(FloatingActionButton);
    expect(fab, findsOneWidget, reason: 'FAB should appear after media is detected');

    // 4. Nhấn vào FAB và xác minh bottom sheet xuất hiện
    await tester.tap(fab);
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsOneWidget, reason: 'Bottom sheet should open on FAB tap');
    expect(find.textContaining('Big_Buck_Bunny_360_10s_1MB.mp4'), findsOneWidget,
        reason: 'Sheet should display the detected media URL');

    // (Tùy chọn) Chụp ảnh màn hình để xác minh giao diện
    // await binding.takeScreenshot('quality_picker_sheet');
  });
}
