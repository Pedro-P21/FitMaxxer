import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static const spacingUnit = 8.0;
  static const componentRadius = 18.0;
  static const screenPadding = 20.0;

  static const primaryGradient = LinearGradient(
    begin: Alignment(-0.066, -2.245),
    end: Alignment(0.066, 2.245),
    colors: [
      AppColors.gradientStart,
      AppColors.gradientMiddle,
      AppColors.gradientEnd,
    ],
    stops: [0, 0.41429, 0.71429],
  );

  static const targetGradient = LinearGradient(
    begin: Alignment(-0.526, -1.50),
    end: Alignment(0.526, 1.50),
    colors: [
      AppColors.gradientStart,
      AppColors.gradientMiddle,
      AppColors.gradientEnd,
    ],
    stops: [0, .41429, .71429],
  );
  static const todayGradient = LinearGradient(
    begin: Alignment(-0.745, -1.34),
    end: Alignment(0.745, 1.34),
    colors: [
      AppColors.gradientStart,
      AppColors.gradientMiddle,
      AppColors.gradientEnd,
    ],
    stops: [0, .41429, .71429],
  );
  static const sessionGradient = LinearGradient(
    begin: Alignment(-0.90, -1.12),
    end: Alignment(0.90, 1.12),
    colors: [
      AppColors.gradientStart,
      AppColors.gradientMiddle,
      AppColors.gradientEnd,
    ],
    stops: [0, .41429, .71429],
  );

  static TextStyle textStyle(
    BuildContext context,
    double size, {
    FontWeight weight = FontWeight.w400,
    Color? color,
    double height = 1.4,
  }) => _textStyle(
    size,
    weight: weight,
    color: color ?? AppColors.of(context).ink,
    height: height,
  );

  static TextStyle _textStyle(
    double size, {
    FontWeight weight = FontWeight.w400,
    required Color color,
    double height = 1.4,
  }) => TextStyle(
    fontFamily: 'Inter',
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
  );

  static ThemeData get light => _build(Brightness.light, AppPalette.light);
  static ThemeData get dark => _build(Brightness.dark, AppPalette.dark);

  static ThemeData _build(Brightness brightness, AppPalette palette) {
    TextStyle text(
      double size, {
      FontWeight weight = FontWeight.w400,
      Color? color,
      double height = 1.4,
    }) => _textStyle(
      size,
      weight: weight,
      color: color ?? palette.ink,
      height: height,
    );
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.blue,
          brightness: brightness,
        ).copyWith(
          primary: palette.blue,
          onPrimary: brightness == Brightness.dark
              ? palette.background
              : AppColors.white,
          secondary: palette.pale,
          onSecondary: palette.blue,
          surface: palette.surface,
          onSurface: palette.ink,
          onSurfaceVariant: palette.muted,
          outline: palette.line,
          error: palette.destructive,
          onError: palette.background,
          surfaceTint: Colors.transparent,
        );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'Inter',
      scaffoldBackgroundColor: palette.background,
      colorScheme: scheme,
      extensions: [palette],
      canvasColor: palette.surface,
      dividerColor: palette.line,
      iconTheme: IconThemeData(color: palette.muted),
      appBarTheme: AppBarThemeData(
        backgroundColor: palette.background,
        foregroundColor: palette.ink,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      textTheme: TextTheme(
        headlineLarge: text(32, weight: FontWeight.w700, height: 1.35),
        headlineMedium: text(28, weight: FontWeight.w700, height: 1.35),
        headlineSmall: text(24, weight: FontWeight.w700),
        titleMedium: text(15, weight: FontWeight.w600),
        bodyLarge: text(16, color: palette.muted, height: 1.35),
        bodyMedium: text(15, color: palette.muted, height: 1.35),
        bodySmall: text(12, color: palette.muted, height: 1.35),
        labelLarge: text(16, weight: FontWeight.w600),
        labelMedium: text(13, weight: FontWeight.w600),
        labelSmall: text(11, weight: FontWeight.w500),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: palette.blue,
        selectionColor: palette.blue.withValues(alpha: .25),
        selectionHandleColor: palette.blue,
      ),
    );
  }
}
