import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/features/onboarding/onboarding_screen.dart';
import 'package:video_downloader_app/features/settings/providers/subscription_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('OnboardingScreen Widget Tests (VGV Standards)', () {
    testWidgets('renders all onboarding screens, checkbox and buttons', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            locale: Locale('vi'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: OnboardingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check first slide title
      expect(find.text('Duyệt web thông minh'), findsOneWidget);
      expect(find.text('Tiếp tục'), findsOneWidget);

      // Tap Next to go to slide 2
      await tester.tap(find.text('Tiếp tục'));
      await tester.pumpAndSettle();
      expect(find.text('Tự động bắt link video'), findsOneWidget);

      // Tap Next to go to slide 3
      await tester.tap(find.text('Tiếp tục'));
      await tester.pumpAndSettle();
      expect(find.text('Tải chất lượng cao & Bảo mật'), findsOneWidget);

      // Tap Next to go to slide 4 (plan comparison)
      await tester.tap(find.text('Tiếp tục'));
      await tester.pumpAndSettle();

      // Check comparative slide text exists
      expect(find.text('Chọn gói dịch vụ của bạn'), findsOneWidget);
      expect(find.text('Bản Free'), findsOneWidget);
      expect(find.text('Bản Pro'), findsOneWidget);
      expect(find.text('Không quảng cáo'), findsOneWidget);

      final element = tester.element(find.byType(OnboardingScreen));
      final container = ProviderScope.containerOf(element);

      // Verify initial subscription state
      expect(container.read(subscriptionProvider).hasUsedFreeTrial, isFalse);

      // 1. Try tapping "Dùng thử Pro 3 ngày miễn phí" without checking terms -> should show SnackBar warning
      await tester.tap(find.text('Dùng thử Pro 3 ngày miễn phí'));
      await tester.pump();
      expect(find.text('Vui lòng đồng ý với Điều khoản Dịch vụ để tiếp tục'), findsOneWidget);
      // Subscription state should NOT change
      expect(container.read(subscriptionProvider).hasUsedFreeTrial, isFalse);

      // 2. Check terms checkbox
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();

      // 3. Tap "Dùng thử Pro 3 ngày miễn phí" with terms checked -> should start trial
      await tester.tap(find.text('Dùng thử Pro 3 ngày miễn phí'));
      await tester.pumpAndSettle();

      // Subscription state should now be updated to show trial active
      expect(container.read(subscriptionProvider).hasUsedFreeTrial, isTrue);
      expect(container.read(subscriptionProvider).isInFreeTrial, isTrue);
    });

    testWidgets('Continue with Free button does not activate trial', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            locale: Locale('vi'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: OnboardingScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      // Go to 4th slide
      await tester.tap(find.text('Tiếp tục')); await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Tiếp tục')); await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Tiếp tục')); await tester.pump(const Duration(milliseconds: 500));

      final element = tester.element(find.byType(OnboardingScreen));
      final container = ProviderScope.containerOf(element);

      // Verify initial subscription state
      expect(container.read(subscriptionProvider).hasUsedFreeTrial, isFalse);

      // Agree to terms
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();

      // Tap "Tiếp tục với bản Free"
      await tester.tap(find.text('Tiếp tục với bản Free'));
      await tester.pumpAndSettle();

      // Subscription state should NOT have activated trial
      expect(container.read(subscriptionProvider).hasUsedFreeTrial, isFalse);
      expect(container.read(subscriptionProvider).isInFreeTrial, isFalse);
    });
  });
}
