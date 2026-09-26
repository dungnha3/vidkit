import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';
import 'package:video_downloader_app/services/battery_optimization_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'opens general battery settings when exemption is not enabled',
    () async {
      var openCalls = 0;
      final service = BatteryOptimizationService(
        isPlatformSupported: () => true,
        readIsIgnoringOptimizations: () async => false,
        openBatterySettings: () async => openCalls++,
      );

      final result = await service.openSettingsIfNeeded();

      expect(result, BatteryOptimizationAction.settingsOpened);
      expect(openCalls, 1);
    },
  );

  test(
    'does not open settings when battery exemption is already enabled',
    () async {
      var openCalls = 0;
      final service = BatteryOptimizationService(
        isPlatformSupported: () => true,
        readIsIgnoringOptimizations: () async => true,
        openBatterySettings: () async => openCalls++,
      );

      final result = await service.openSettingsIfNeeded();

      expect(result, BatteryOptimizationAction.alreadyEnabled);
      expect(openCalls, 0);
    },
  );

  test('reports unsupported platforms without opening settings', () async {
    var openCalls = 0;
    final service = BatteryOptimizationService(
      isPlatformSupported: () => false,
      readIsIgnoringOptimizations: () async => false,
      openBatterySettings: () async => openCalls++,
    );

    final result = await service.openSettingsIfNeeded();

    expect(result, BatteryOptimizationAction.unsupported);
    expect(openCalls, 0);
  });

  testWidgets(
    'large-download prompt is optional, accurate, themed and safe at 200% text',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var openCalls = 0;
      final service = BatteryOptimizationService(
        isPlatformSupported: () => true,
        readIsIgnoringOptimizations: () async => false,
        openBatterySettings: () async => openCalls++,
      );
      late BuildContext context;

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
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Builder(
              builder: (builderContext) {
                context = builderContext;
                return const Scaffold(body: SizedBox.expand());
              },
            ),
          ),
        ),
      );

      unawaited(service.showDialogIfNeeded(context, fileSizeMb: 101));
      await tester.pumpAndSettle();

      expect(find.text('Allow fewer download interruptions?'), findsOneWidget);
      expect(
        find.text(
          'Android may pause long downloads to save battery. You can optionally review VidKit in system battery settings. Allowing unrestricted background activity can use more battery.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('x8'), findsNothing);
      expect(find.textContaining('Unlimited'), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.tap(find.widgetWithText(TextButton, 'Not now'));
      await tester.pumpAndSettle();

      expect(openCalls, 0);
    },
  );
}
