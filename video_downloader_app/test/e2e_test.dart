import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/main.dart' as app;
import 'package:flutter/material.dart';

void main() {
  testWidgets('Massive User Journey E2E Test', (tester) async {
    // Tăng thời gian timeout cho test lớn
    app.main();
    await tester.pumpAndSettle();

    // ==========================================
    // 1. BYPASS ONBOARDING
    // ==========================================
    final getStartedBtn = find.text('Get Started');
    if (getStartedBtn.evaluate().isNotEmpty) {
      await tester.tap(getStartedBtn);
      await tester.pumpAndSettle();
    }

    // ==========================================
    // 2. BROWSER TAB EXPERIENCES
    // ==========================================
    final browserTab = find.byIcon(Icons.language);
    if (browserTab.evaluate().isNotEmpty) {
      await tester.tap(browserTab);
      await tester.pumpAndSettle();
      
      // Tìm thanh địa chỉ & Gõ từ khóa tìm kiếm
      final inkWellFinder = find.byType(InkWell);
      if (inkWellFinder.evaluate().isNotEmpty) {
        await tester.tap(inkWellFinder.first);
        await tester.pumpAndSettle();
        
        final textFieldFinder = find.byType(TextField);
        if (textFieldFinder.evaluate().isNotEmpty) {
          // Gõ tìm kiếm bình thường
          await tester.enterText(textFieldFinder.first, 'hướng dẫn nấu ăn');
          await tester.testTextInput.receiveAction(TextInputAction.done);
          await tester.pumpAndSettle(const Duration(seconds: 1));
          
          // Mở lại thanh địa chỉ và Xóa text
          await tester.tap(inkWellFinder.first);
          await tester.pumpAndSettle();
          await tester.enterText(textFieldFinder.first, '');
          await tester.pumpAndSettle();
          
          // Gõ link chứa ký tự đặc biệt
          await tester.enterText(textFieldFinder.first, 'https://youtube.com/watch?v=123&*()');
          await tester.testTextInput.receiveAction(TextInputAction.done);
          await tester.pumpAndSettle(const Duration(seconds: 1));
        }
      }

      // Thử bấm các Quick Links (Nếu có)
      final quickLinks = find.text('YouTube');
      if (quickLinks.evaluate().isNotEmpty) {
        await tester.tap(quickLinks.first);
        await tester.pumpAndSettle(const Duration(seconds: 1));
      }

      // Bấm Menu Trình Duyệt (dấu 3 chấm)
      final moreIcon = find.byIcon(Icons.more_vert);
      if (moreIcon.evaluate().isNotEmpty) {
        await tester.tap(moreIcon.first);
        await tester.pumpAndSettle();
        // Cố gắng đóng menu bằng cách tap ra ngoài
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
      }
    }

    // ==========================================
    // 3. DOWNLOADS TAB EXPERIENCES
    // ==========================================
    final downloadsTab = find.byIcon(Icons.download);
    if (downloadsTab.evaluate().isNotEmpty) {
      await tester.tap(downloadsTab);
      await tester.pumpAndSettle();

      // Test Filters (All, Video, Audio)
      final videoFilter = find.text('Video');
      final audioFilter = find.text('Audio');
      
      if (videoFilter.evaluate().isNotEmpty) {
        await tester.tap(videoFilter.first);
        await tester.pumpAndSettle();
      }
      if (audioFilter.evaluate().isNotEmpty) {
        await tester.tap(audioFilter.first);
        await tester.pumpAndSettle();
      }
    }

    // ==========================================
    // 4. LIBRARY TAB EXPERIENCES
    // ==========================================
    final libraryTab = find.byIcon(Icons.folder);
    if (libraryTab.evaluate().isNotEmpty) {
      await tester.tap(libraryTab);
      await tester.pumpAndSettle();

      // Tương tác với Vault
      final vaultIcon = find.byIcon(Icons.security);
      if (vaultIcon.evaluate().isNotEmpty) {
        await tester.tap(vaultIcon);
        await tester.pumpAndSettle();
        
        // Thoát Vault
        final backBtn = find.byIcon(Icons.arrow_back);
        if (backBtn.evaluate().isNotEmpty) {
          await tester.tap(backBtn.first);
          await tester.pumpAndSettle();
        } else {
          final cancelText = find.text('Cancel');
          if (cancelText.evaluate().isNotEmpty) {
            await tester.tap(cancelText.first);
            await tester.pumpAndSettle();
          }
        }
      }

      // Tương tác Sort/Filter
      final filterIcon = find.byIcon(Icons.filter_list);
      if (filterIcon.evaluate().isNotEmpty) {
        await tester.tap(filterIcon);
        await tester.pumpAndSettle();
        // Thoát dialog
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
      }

      // ==========================================
      // 5. SETTINGS EXPERIENCES
      // ==========================================
      final settingsIcon = find.byIcon(Icons.settings);
      if (settingsIcon.evaluate().isNotEmpty) {
        await tester.tap(settingsIcon);
        await tester.pumpAndSettle();
        
        // Lướt qua các cài đặt và toggle các Switch (VD: Dark Mode, AdBlock)
        final switches = find.byType(Switch);
        for (int i = 0; i < switches.evaluate().length; i++) {
          await tester.tap(switches.at(i));
          await tester.pumpAndSettle();
        }

        // Bấm vào các menu con (VD: Network, Security, About)
        final listTiles = find.byType(ListTile);
        if (listTiles.evaluate().length > 3) {
          // Bấm thử một menu con
          await tester.tap(listTiles.at(2));
          await tester.pumpAndSettle();
          
          // Bấm Back
          final backBtn = find.byIcon(Icons.arrow_back);
          if (backBtn.evaluate().isNotEmpty) {
            await tester.tap(backBtn.first);
            await tester.pumpAndSettle();
          }
        }
        
        // Cuộn xuống cuối Settings
        await tester.drag(find.byType(ListView).first, const Offset(0, -500));
        await tester.pumpAndSettle();

        // Thoát Settings
        final finalBackBtn = find.byIcon(Icons.arrow_back);
        if (finalBackBtn.evaluate().isNotEmpty) {
          await tester.tap(finalBackBtn.first);
          await tester.pumpAndSettle();
        }
      }
    }
  });
}
