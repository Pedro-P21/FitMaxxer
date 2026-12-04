import 'package:material_ui/material_ui.dart';

/// Colours from the FitMaxxer Figma component library.
abstract final class AppColors {
  static AppPalette of(BuildContext context) =>
      Theme.of(context).extension<AppPalette>() ?? AppPalette.light;

  static const background = Color(0xFFF3F7FD);
  static const ink = Color(0xFF102849);
  static const blue = Color(0xFF1761E8);
  static const muted = Color(0xFF526781);
  static const pale = Color(0xFFE8F1FF);
  static const macroProtein = Color(0xFFEABF20);
  static const macroCarbs = Color(0xFF28C76F);
  static const macroFat = Color(0xFFE5484D);
  static const success = Color(0xFF187A45);
  static const warning = Color(0xFF8A6100);
  static const warningBackground = Color(0xFFFFF5D6);
  static const successBackground = Color(0xFFE6F5EC);
  static const line = Color(0xFFD9E5F4);
  static const white = Color(0xFFFFFFFF);
  static const destructive = Color(0xFFB42C36);
  static const destructiveBackground = Color(0xFFFFF0F0);
  static const gradientStart = Color(0xFF063EAC);
  static const gradientMiddle = Color(0xFF217AF1);
  static const gradientEnd = Color(0xFF72D5FC);
}

/// Semantic colours shared by screens, fields, menus, and navigation.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.ink,
    required this.blue,
    required this.muted,
    required this.pale,
    required this.line,
    required this.success,
    required this.successBackground,
    required this.warning,
    required this.warningBackground,
    required this.destructive,
    required this.destructiveBackground,
  });
  final Color background;
  final Color surface;
  final Color ink;
  final Color blue;
  final Color muted;
  final Color pale;
  final Color line;
  final Color success;
  final Color successBackground;
  final Color warning;
  final Color warningBackground;
  final Color destructive;
  final Color destructiveBackground;

  static const light = AppPalette(
    background: AppColors.background,
    surface: AppColors.white,
    ink: AppColors.ink,
    blue: AppColors.blue,
    muted: AppColors.muted,
    pale: AppColors.pale,
    line: AppColors.line,
    success: AppColors.success,
    successBackground: AppColors.successBackground,
    warning: AppColors.warning,
    warningBackground: AppColors.warningBackground,
    destructive: AppColors.destructive,
    destructiveBackground: AppColors.destructiveBackground,
  );
  static const dark = AppPalette(
    background: Color(0xFF0B1220),
    surface: Color(0xFF162238),
    ink: Color(0xFFEDF3FC),
    blue: Color(0xFF7BAFFF),
    muted: Color(0xFFA6B6CD),
    pale: Color(0xFF203654),
    line: Color(0xFF30435E),
    success: Color(0xFF75E0A5),
    successBackground: Color(0xFF173A2D),
    warning: Color(0xFFFFD477),
    warningBackground: Color(0xFF3B301B),
    destructive: Color(0xFFFF929B),
    destructiveBackground: Color(0xFF40232D),
  );

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? ink,
    Color? blue,
    Color? muted,
    Color? pale,
    Color? line,
    Color? success,
    Color? successBackground,
    Color? warning,
    Color? warningBackground,
    Color? destructive,
    Color? destructiveBackground,
  }) => AppPalette(
    background: background ?? this.background,
    surface: surface ?? this.surface,
    ink: ink ?? this.ink,
    blue: blue ?? this.blue,
    muted: muted ?? this.muted,
    pale: pale ?? this.pale,
    line: line ?? this.line,
    success: success ?? this.success,
    successBackground: successBackground ?? this.successBackground,
    warning: warning ?? this.warning,
    warningBackground: warningBackground ?? this.warningBackground,
    destructive: destructive ?? this.destructive,
    destructiveBackground: destructiveBackground ?? this.destructiveBackground,
  );

  @override
  AppPalette lerp(covariant AppPalette? other, double t) {
    if (other == null) return this;
    return AppPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      blue: Color.lerp(blue, other.blue, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      pale: Color.lerp(pale, other.pale, t)!,
      line: Color.lerp(line, other.line, t)!,
      success: Color.lerp(success, other.success, t)!,
      successBackground: Color.lerp(
        successBackground,
        other.successBackground,
        t,
      )!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningBackground: Color.lerp(
        warningBackground,
        other.warningBackground,
        t,
      )!,
      destructive: Color.lerp(destructive, other.destructive, t)!,
      destructiveBackground: Color.lerp(
        destructiveBackground,
        other.destructiveBackground,
        t,
      )!,
    );
  }
}
