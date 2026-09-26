import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_downloader_app/theme/app_theme.dart';

void main() {
  group('AppTheme', () {
    test('uses the approved VidKit palette through semantic color roles', () {
      expect(AppTheme.light.colorScheme.primary, const Color(0xFF2F6BFF));
      expect(AppTheme.light.colorScheme.onSurface, const Color(0xFF0B1220));
      expect(AppTheme.light.scaffoldBackgroundColor, const Color(0xFFEEF1F7));
      expect(AppTheme.dark.scaffoldBackgroundColor, const Color(0xFF0F1B3D));
      expect(AppTheme.dark.colorScheme.secondary, const Color(0xFFD9A441));
    });

    test('keeps ordinary controls flat and reserves overlay elevation', () {
      expect(AppTheme.light.cardTheme.elevation, 0);
      expect(AppTheme.light.appBarTheme.elevation, 0);
      expect(AppTheme.light.filledButtonTheme.style?.elevation?.resolve({}), 0);
      expect(AppTheme.light.dialogTheme.elevation, greaterThan(0));
    });

    test('keeps transient feedback on the approved ink surface', () {
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        final snackBar = theme.snackBarTheme;
        expect(snackBar.behavior, SnackBarBehavior.floating);
        expect(snackBar.backgroundColor, VidKitColors.ink);
        expect(snackBar.contentTextStyle?.color, Colors.white);
        expect(snackBar.insetPadding, const EdgeInsets.all(UiSpacing.related));
        expect(
          snackBar.shape,
          isA<RoundedRectangleBorder>().having(
            (shape) => shape.borderRadius,
            'borderRadius',
            BorderRadius.circular(UiRadius.card),
          ),
        );
      }
    });

    test('uses the approved display and body typography hierarchy', () {
      expect(AppTheme.light.textTheme.headlineSmall?.fontFamily, 'Sora');
      expect(AppTheme.light.textTheme.titleLarge?.fontFamily, 'Sora');
      expect(AppTheme.light.textTheme.bodyLarge?.fontFamily, 'Inter');
      expect(AppTheme.light.textTheme.labelLarge?.fontFamily, 'Sora');
    });

    testWidgets('applies shared shapes to buttons, fields, and dialogs', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) {
              final theme = Theme.of(context);
              final buttonShape = theme.filledButtonTheme.style?.shape?.resolve(
                {},
              );
              final inputBorder = theme.inputDecorationTheme.border;
              final dialogShape = theme.dialogTheme.shape;

              expect(
                buttonShape,
                isA<RoundedRectangleBorder>().having(
                  (shape) => shape.borderRadius,
                  'borderRadius',
                  BorderRadius.circular(UiRadius.card),
                ),
              );
              expect(
                inputBorder,
                isA<OutlineInputBorder>().having(
                  (border) => border.borderRadius,
                  'borderRadius',
                  BorderRadius.circular(UiRadius.card),
                ),
              );
              expect(
                dialogShape,
                isA<RoundedRectangleBorder>().having(
                  (shape) => shape.borderRadius,
                  'borderRadius',
                  BorderRadius.circular(UiRadius.large),
                ),
              );
              return const SizedBox.shrink();
            },
          ),
        ),
      );
    });
  });
}
