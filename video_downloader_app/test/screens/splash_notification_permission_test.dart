import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/features/onboarding/onboarding_screen.dart';
import 'package:video_downloader_app/features/onboarding/splash_screen.dart';
import 'package:video_downloader_app/features/settings/providers/app_settings_provider.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/theme/app_theme.dart';
import 'package:video_downloader_app/widgets/app_logo.dart';

class _OnboardingPendingNotifier extends OnboardingCompletedNotifier {
  @override
  FutureOr<bool> build() => false;
}

class _DelayedHydrationOnboardingNotifier extends OnboardingCompletedNotifier {
  final Future<bool> future;
  _DelayedHydrationOnboardingNotifier(this.future);

  @override
  FutureOr<bool> build() => future;
}

class _FailingHydrationOnboardingNotifier extends OnboardingCompletedNotifier {
  bool fail;
  _FailingHydrationOnboardingNotifier({this.fail = true});

  @override
  FutureOr<bool> build() async {
    if (fail) throw Exception('Filesystem error');
    return false;
  }

  @override
  Future<void> reload() async {
    state = const AsyncLoading();
    if (fail) {
      state = AsyncError(Exception('Filesystem error'), StackTrace.empty);
    } else {
      state = const AsyncData(false);
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('splash never requests notification permission', (tester) async {
    const foregroundTaskChannel = MethodChannel(
      'flutter_foreground_task/methods',
    );
    final foregroundCalls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(foregroundTaskChannel, (call) async {
          foregroundCalls.add(call.method);
          return 0;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(foregroundTaskChannel, null),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingCompletedProvider.overrideWith(
            _OnboardingPendingNotifier.new,
          ),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SplashScreenWidget(),
        ),
      ),
    );
    await tester.pump();

    expect(foregroundCalls, isNot(contains('requestNotificationPermission')));
    await tester.pump(const Duration(milliseconds: 1800));
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('splash reflows at 320dp with 200% text', (tester) async {
    tester.view.physicalSize = const Size(640, 960);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingCompletedProvider.overrideWith(
            _OnboardingPendingNotifier.new,
          ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const SplashScreenWidget(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('VidKit - Video Downloader & Tool'), findsOneWidget);
    expect(find.text('BROWSE · SAVE · ORGANIZE'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1800));
  });

  testWidgets('uses the approved flat splash hierarchy', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingCompletedProvider.overrideWith(
            _OnboardingPendingNotifier.new,
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SplashScreenWidget(),
        ),
      ),
    );
    await tester.pump();

    final logo = tester.widget<AppLogo>(find.byType(AppLogo));
    expect(logo.size, 96);
    expect(logo.withShadow, isFalse);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1800));
  });

  testWidgets('splash waits for delayed hydration before routing', (
    tester,
  ) async {
    final completer = Completer<bool>();
    final delayedNotifier = _DelayedHydrationOnboardingNotifier(
      completer.future,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingCompletedProvider.overrideWith(() => delayedNotifier),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SplashScreenWidget(),
        ),
      ),
    );
    await tester.pump();

    // After 1800ms, hydration is still pending so splash must NOT route prematurely
    await tester.pump(const Duration(milliseconds: 1800));
    expect(find.byType(SplashScreenWidget), findsOneWidget);
    expect(find.byType(OnboardingScreen), findsNothing);

    // Now hydration finishes with false (first-run)
    completer.complete(false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    // Routes to OnboardingScreen
    expect(find.byType(OnboardingScreen, skipOffstage: false), findsOneWidget);
  });

  testWidgets(
    'splash presents recoverable error and retry when storage read throws',
    (tester) async {
      final failingNotifier = _FailingHydrationOnboardingNotifier(fail: true);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onboardingCompletedProvider.overrideWith(() => failingNotifier),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SplashScreenWidget(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1800));

      // Must NOT treat error as first-run onboarding
      expect(find.byType(OnboardingScreen), findsNothing);
      expect(find.text('Content could not be loaded.'), findsOneWidget);
      expect(find.byKey(const ValueKey('splash-retry-button')), findsOneWidget);

      // Fix failure and tap retry
      failingNotifier.fail = false;
      await tester.tap(find.byKey(const ValueKey('splash-retry-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1800));
      await tester.pump(const Duration(milliseconds: 450));

      // Successfully routes
      expect(find.byType(OnboardingScreen, skipOffstage: false), findsOneWidget);
    },
  );
}
