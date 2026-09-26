import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/downloads/providers/downloads_provider.dart';
import 'package:video_downloader_app/features/onboarding/onboarding_screen.dart';
import 'package:video_downloader_app/features/settings/providers/app_settings_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

class _MemoryOnboardingCompletedNotifier extends OnboardingCompletedNotifier {
  @override
  FutureOr<bool> build() => false;

  @override
  Future<void> setCompleted(bool value) async => state = AsyncData(value);
}

class _MemoryAnalyticsEnabledNotifier extends AnalyticsEnabledNotifier {
  @override
  bool build() => false;

  @override
  Future<void> toggle(bool value) async => state = value;
}

class _EmptyDownloadsNotifier extends DownloadsListNotifier {
  @override
  List<DownloadTask> build() => const [];
}

class _DelayedOnboardingCompletedNotifier extends OnboardingCompletedNotifier {
  final Future<void> Function() onSetCompleted;
  _DelayedOnboardingCompletedNotifier({required this.onSetCompleted});

  @override
  FutureOr<bool> build() => false;

  @override
  Future<void> setCompleted(bool value) async {
    await onSetCompleted();
    state = AsyncData(value);
  }
}

class _FailingOnboardingCompletedNotifier extends OnboardingCompletedNotifier {
  final bool Function() shouldFail;
  _FailingOnboardingCompletedNotifier({required this.shouldFail});

  @override
  FutureOr<bool> build() => false;

  @override
  Future<void> setCompleted(bool value) async {
    if (shouldFail()) {
      throw Exception('Disk I/O error');
    }
    state = AsyncData(value);
  }
}

class _FailingAnalyticsEnabledNotifier extends AnalyticsEnabledNotifier {
  @override
  bool build() => false;

  @override
  Future<void> toggle(bool value) async {
    throw Exception('Consent service exception');
  }
}

void main() {
  Future<ProviderContainer> pumpOnboarding(
    WidgetTester tester, {
    Locale locale = const Locale('vi'),
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: ProviderScope(
          overrides: [
            onboardingCompletedProvider.overrideWith(
              _MemoryOnboardingCompletedNotifier.new,
            ),
            analyticsEnabledProvider.overrideWith(
              _MemoryAnalyticsEnabledNotifier.new,
            ),
            downloadsListProvider.overrideWith(
              _EmptyDownloadsNotifier.new,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const OnboardingScreen(),
          ),
        ),
      ),
    );
    await tester.pump();

    return ProviderScope.containerOf(
      tester.element(find.byType(OnboardingScreen)),
    );
  }

  Future<void> advanceToFinalSlide(WidgetTester tester) async {
    final nextFinder = find.byType(FilledButton);
    await tester.tap(nextFinder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(nextFinder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  group('OnboardingScreen', () {
    testWidgets('matches the approved first-screen visual hierarchy', (
      tester,
    ) async {
      await pumpOnboarding(tester, locale: const Locale('en'));

      final iconTile = tester.widget<Container>(
        find.byKey(const ValueKey('onboarding-icon-tile')),
      );
      expect(iconTile.constraints?.maxWidth, 112);
      expect(iconTile.constraints?.maxHeight, 112);
      expect(find.text('Skip'), findsOneWidget);

      final nextButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Next'),
      );
      expect(
        nextButton.style?.minimumSize?.resolve({}),
        const Size.fromHeight(56),
      );
    });

    testWidgets('announces the current onboarding step', (tester) async {
      await pumpOnboarding(tester, locale: const Locale('en'));

      expect(find.bySemanticsLabel('Step 1 of 3'), findsOneWidget);

      await tester.tap(find.text('Next'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.bySemanticsLabel('Step 2 of 3'), findsOneWidget);
    });

    testWidgets('keeps final consent controls usable at 320dp and 200% text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await pumpOnboarding(tester, textScale: 2);
      await advanceToFinalSlide(tester);

      expect(find.byType(Checkbox), findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);
      expect(find.text('Bắt đầu'), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(Checkbox)).label,
        contains('Tôi đồng ý'),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('presents the current three-step onboarding journey', (
      tester,
    ) async {
      await pumpOnboarding(tester);

      expect(find.text('Duyệt web thông minh'), findsOneWidget);
      await tester.tap(find.text('Tiếp tục'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Tự động bắt link video'), findsOneWidget);
      await tester.tap(find.text('Tiếp tục'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Tải chất lượng cao & Bảo mật'), findsOneWidget);
      expect(find.text('Bắt đầu'), findsOneWidget);
      expect(find.byType(Checkbox), findsOneWidget);
      expect(find.text('Chia sẻ dữ liệu chẩn đoán'), findsOneWidget);
      expect(find.text('Dùng thử Pro 3 ngày miễn phí'), findsNothing);
    });

    testWidgets('requires terms and keeps diagnostics opt-in', (tester) async {
      final container = await pumpOnboarding(tester);
      await advanceToFinalSlide(tester);

      await tester.tap(find.text('Bắt đầu'));
      await tester.pump();

      expect(
        find.text('Vui lòng đồng ý với Điều khoản sử dụng để tiếp tục'),
        findsOneWidget,
      );
      expect(container.read(onboardingCompletedProvider).value, isFalse);
      expect(container.read(analyticsEnabledProvider), isFalse);

      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      await tester.tap(find.text('Bắt đầu'));
      await tester.idle();

      expect(container.read(onboardingCompletedProvider).value, isTrue);
      expect(container.read(analyticsEnabledProvider), isFalse);
    });

    testWidgets('enables diagnostics only after explicit opt-in', (
      tester,
    ) async {
      final container = await pumpOnboarding(tester);
      await advanceToFinalSlide(tester);

      await tester.tap(find.byType(Switch));
      await tester.pump();
      expect(container.read(analyticsEnabledProvider), isFalse);

      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      await tester.tap(find.text('Bắt đầu'));
      await tester.idle();

      expect(container.read(onboardingCompletedProvider).value, isTrue);
      expect(container.read(analyticsEnabledProvider), isTrue);
    });

    testWidgets(
      'atomic pending state disables controls and prevents duplicate completion',
      (tester) async {
        final completer = Completer<void>();
        var completionAttempts = 0;

        final container = await pumpOnboarding(
          tester,
          locale: const Locale('en'),
        );
        await advanceToFinalSlide(tester);

        await tester.tap(find.byType(Checkbox));
        await tester.pump();

        final delayedNotifier = _DelayedOnboardingCompletedNotifier(
          onSetCompleted: () {
            completionAttempts++;
            return completer.future;
          },
        );
        container.updateOverrides([
          onboardingCompletedProvider.overrideWith(() => delayedNotifier),
          analyticsEnabledProvider.overrideWith(
            _MemoryAnalyticsEnabledNotifier.new,
          ),
          downloadsListProvider.overrideWith(
            _EmptyDownloadsNotifier.new,
          ),
        ]);

        await tester.tap(find.text('Get started'));
        await tester.pump();

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        final button = tester.widget<FilledButton>(find.byType(FilledButton));
        expect(button.onPressed, isNull);

        final checkbox = tester.widget<Checkbox>(find.byType(Checkbox));
        expect(checkbox.onChanged, isNull);

        final switchTile = tester.widget<SwitchListTile>(
          find.byType(SwitchListTile),
        );
        expect(switchTile.onChanged, isNull);

        expect(completionAttempts, 1);

        await tester.tap(find.byType(FilledButton), warnIfMissed: false);
        await tester.pump();
        expect(completionAttempts, 1);

        completer.complete();
        await tester.idle();
      },
    );

    testWidgets(
      'persistence failure preserves truthful state and presents retry feedback',
      (tester) async {
        var failPersistence = true;
        final failingNotifier = _FailingOnboardingCompletedNotifier(
          shouldFail: () => failPersistence,
        );

        final container = await pumpOnboarding(
          tester,
          locale: const Locale('en'),
        );
        await advanceToFinalSlide(tester);

        await tester.tap(find.byType(Checkbox));
        await tester.pump();

        container.updateOverrides([
          onboardingCompletedProvider.overrideWith(() => failingNotifier),
          analyticsEnabledProvider.overrideWith(
            _MemoryAnalyticsEnabledNotifier.new,
          ),
          downloadsListProvider.overrideWith(
            _EmptyDownloadsNotifier.new,
          ),
        ]);

        await tester.tap(find.text('Get started'));
        await tester.pump();
        await tester.idle();

        expect(container.read(onboardingCompletedProvider).value, isFalse);

        expect(
          find.text('The operation could not be completed. Please try again.'),
          findsOneWidget,
        );
        expect(find.text('Retry'), findsOneWidget);
        expect(find.text('Get started'), findsOneWidget);

        failPersistence = false;
        await tester.tap(find.text('Retry'), warnIfMissed: false);
        await tester.idle();

        expect(container.read(onboardingCompletedProvider).value, isTrue);
      },
    );

    testWidgets(
      'diagnostics consent failure keeps user on final step with error feedback',
      (tester) async {
        final failingAnalytics = _FailingAnalyticsEnabledNotifier();
        final container = await pumpOnboarding(
          tester,
          locale: const Locale('en'),
        );
        await advanceToFinalSlide(tester);

        await tester.tap(find.byType(Checkbox));
        await tester.pump();

        container.updateOverrides([
          onboardingCompletedProvider.overrideWith(
            _MemoryOnboardingCompletedNotifier.new,
          ),
          analyticsEnabledProvider.overrideWith(() => failingAnalytics),
          downloadsListProvider.overrideWith(
            _EmptyDownloadsNotifier.new,
          ),
        ]);

        await tester.tap(find.text('Get started'));
        await tester.pump();
        await tester.idle();

        expect(container.read(onboardingCompletedProvider).value, isFalse);

        expect(
          find.text('The operation could not be completed. Please try again.'),
          findsOneWidget,
        );
        expect(find.text('Get started'), findsOneWidget);
      },
    );
  });
}
