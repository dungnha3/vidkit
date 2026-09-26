import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/l10n/app_localizations.dart';

extension PumpApp on WidgetTester {
  /// VGV Signature Extension method to pump a widget wrapped in
  /// [ProviderScope], [MaterialApp], and [AppLocalizations].
  Future<void> pumpApp(
    Widget widget, {
    List<dynamic> overrides = const [],
    Locale? locale,
  }) {
    return pumpWidget(
      ProviderScope(
        overrides: overrides.cast(),
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: widget,
        ),
      ),
    );
  }
}
