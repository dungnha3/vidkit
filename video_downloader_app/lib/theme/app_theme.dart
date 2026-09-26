import 'package:flutter/material.dart';

abstract final class UiSpacing {
  static const double compact = 8;
  static const double related = 12;
  static const double standard = 16;
  static const double content = 20;
  static const double section = 24;
  static const double spacious = 32;
}

abstract final class UiRadius {
  static const double small = 6;
  static const double control = 8;
  static const double card = 12;
  static const double overlay = 16;
  static const double large = 24;
  static const double feature = 32;
}

abstract final class VidKitColors {
  static const ink = Color(0xFF0B1220);
  static const navy = Color(0xFF0F1B3D);
  static const navyRaised = Color(0xFF152249);
  static const primary = Color(0xFF2F6BFF);
  static const primaryPressed = Color(0xFF1E50E0);
  static const success = Color(0xFF17A673);
  static const pro = Color(0xFFD9A441);
  static const proDark = Color(0xFFC88A2A);
  static const error = Color(0xFFE5484D);
  static const canvas = Color(0xFFEEF1F7);
  static const softSurface = Color(0xFFF6F8FC);
  static const border = Color(0xFFE5E9F2);
  static const divider = Color(0xFFF1F3F9);
  static const muted = Color(0xFF6B7690);
  static const subtle = Color(0xFF9AA4BD);
  static const disabled = Color(0xFFC9D1E3);
  static const proSurface = Color(0xFFFFF8EC);
}

abstract final class AppTheme {
  static final ThemeData light = _build(
    const ColorScheme.light(
      primary: VidKitColors.primary,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFEAF0FF),
      onPrimaryContainer: VidKitColors.primaryPressed,
      secondary: VidKitColors.navy,
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFEAF0FF),
      onSecondaryContainer: VidKitColors.navy,
      tertiary: VidKitColors.pro,
      onTertiary: VidKitColors.ink,
      error: VidKitColors.error,
      onError: Colors.white,
      surface: Colors.white,
      onSurface: VidKitColors.ink,
      onSurfaceVariant: VidKitColors.muted,
      outline: VidKitColors.border,
      outlineVariant: VidKitColors.divider,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: VidKitColors.softSurface,
      surfaceContainer: VidKitColors.canvas,
    ),
    scaffoldBackground: VidKitColors.canvas,
  );

  static final ThemeData dark = _build(
    const ColorScheme.dark(
      primary: Color(0xFF8EADFF),
      onPrimary: VidKitColors.navy,
      primaryContainer: VidKitColors.primaryPressed,
      onPrimaryContainer: Colors.white,
      secondary: VidKitColors.pro,
      onSecondary: VidKitColors.ink,
      secondaryContainer: VidKitColors.navyRaised,
      onSecondaryContainer: Colors.white,
      tertiary: VidKitColors.success,
      onTertiary: VidKitColors.ink,
      error: Color(0xFFFF8F8F),
      onError: VidKitColors.ink,
      surface: VidKitColors.navyRaised,
      onSurface: Colors.white,
      onSurfaceVariant: Color(0xFFC9D1E3),
      outline: Color(0xFF34415F),
      outlineVariant: Color(0xFF263453),
      surfaceContainerLowest: VidKitColors.navy,
      surfaceContainerLow: VidKitColors.navyRaised,
      surfaceContainer: Color(0xFF16244F),
    ),
    scaffoldBackground: VidKitColors.navy,
  );

  static ThemeData _build(
    ColorScheme colorScheme, {
    required Color scaffoldBackground,
  }) {
    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(UiRadius.card),
    );
    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(UiRadius.overlay),
      side: BorderSide(color: colorScheme.outline),
    );
    final overlayShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(UiRadius.large),
    );
    final baseTextTheme = colorScheme.brightness == Brightness.light
        ? ThemeData.light().textTheme
        : ThemeData.dark().textTheme;
    final bodyTextTheme = baseTextTheme.apply(
      fontFamily: 'Inter',
      bodyColor: colorScheme.onSurface,
      displayColor: colorScheme.onSurface,
    );
    final textTheme = bodyTextTheme.copyWith(
      displayLarge: bodyTextTheme.displayLarge?.copyWith(fontFamily: 'Sora'),
      displayMedium: bodyTextTheme.displayMedium?.copyWith(fontFamily: 'Sora'),
      displaySmall: bodyTextTheme.displaySmall?.copyWith(fontFamily: 'Sora'),
      headlineLarge: bodyTextTheme.headlineLarge?.copyWith(fontFamily: 'Sora'),
      headlineMedium: bodyTextTheme.headlineMedium?.copyWith(
        fontFamily: 'Sora',
      ),
      headlineSmall: bodyTextTheme.headlineSmall?.copyWith(fontFamily: 'Sora'),
      titleLarge: bodyTextTheme.titleLarge?.copyWith(fontFamily: 'Sora'),
      titleMedium: bodyTextTheme.titleMedium?.copyWith(fontFamily: 'Sora'),
      titleSmall: bodyTextTheme.titleSmall?.copyWith(fontFamily: 'Sora'),
      labelLarge: bodyTextTheme.labelLarge?.copyWith(fontFamily: 'Sora'),
      labelMedium: bodyTextTheme.labelMedium?.copyWith(fontFamily: 'Sora'),
      labelSmall: bodyTextTheme.labelSmall?.copyWith(fontFamily: 'Sora'),
    );
    const buttonPadding = EdgeInsets.symmetric(
      horizontal: UiSpacing.standard,
      vertical: UiSpacing.related,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: colorScheme.brightness,
      colorScheme: colorScheme,
      primaryColor: colorScheme.primary,
      scaffoldBackgroundColor: scaffoldBackground,
      fontFamily: 'Inter',
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: cardShape,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          minimumSize: const Size(48, 48),
          padding: buttonPadding,
          shape: controlShape,
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          minimumSize: const Size(48, 48),
          padding: buttonPadding,
          shape: controlShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: buttonPadding,
          shape: controlShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: UiSpacing.related),
          shape: controlShape,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerLow,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: UiSpacing.standard,
          vertical: UiSpacing.related,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(UiRadius.card),
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(UiRadius.card),
          borderSide: BorderSide(color: colorScheme.outline),
        ),
      ),
      dialogTheme: DialogThemeData(
        elevation: 6,
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: overlayShape,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        elevation: 1,
        modalElevation: 6,
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(UiRadius.large),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        elevation: 6,
        behavior: SnackBarBehavior.floating,
        backgroundColor: VidKitColors.ink,
        contentTextStyle: const TextStyle(color: Colors.white),
        actionTextColor: colorScheme.primary,
        insetPadding: const EdgeInsets.all(UiSpacing.related),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(UiRadius.card),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: colorScheme.surface,
        indicatorColor: colorScheme.primaryContainer,
        labelTextStyle: WidgetStatePropertyAll(
          textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      dividerTheme: DividerThemeData(color: colorScheme.outlineVariant),
    );
  }
}
