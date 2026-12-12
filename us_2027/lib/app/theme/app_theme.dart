import 'package:material_ui/material_ui.dart';

import 'celebration_colors.dart';

abstract final class AppTheme {
  static const serif = 'Fraunces';
  static const sans = 'Manrope';

  /// Standard motion tokens.
  static const fast = Duration(milliseconds: 180);
  static const medium = Duration(milliseconds: 400);
  static const slow = Duration(milliseconds: 700);
  static const ease = Curves.easeOutCubic;

  static ThemeData build() {
    const c = CelebrationColors.standard;

    final scheme = ColorScheme.fromSeed(
      seedColor: c.champagne,
      brightness: Brightness.dark,
    ).copyWith(
      primary: c.champagne,
      onPrimary: c.midnight,
      secondary: c.rose,
      onSecondary: c.midnight,
      surface: c.ink,
      onSurface: c.pearl,
      onSurfaceVariant: c.mist,
      outline: c.mist.withValues(alpha: 0.4),
    );

    TextStyle serifStyle(double size, {FontWeight weight = FontWeight.w400, double height = 1.1}) => TextStyle(
          fontFamily: serif,
          fontSize: size,
          fontWeight: weight,
          height: height,
          color: c.pearl,
        );

    TextStyle sansStyle(double size, {FontWeight weight = FontWeight.w400, double height = 1.5, double spacing = 0}) =>
        TextStyle(
          fontFamily: sans,
          fontSize: size,
          fontWeight: weight,
          height: height,
          letterSpacing: spacing,
          color: c.pearl,
        );

    final text = TextTheme(
      displayLarge: serifStyle(96, height: 1.0),
      displayMedium: serifStyle(64, height: 1.0),
      displaySmall: serifStyle(44),
      headlineLarge: serifStyle(36),
      headlineMedium: serifStyle(28, height: 1.2),
      headlineSmall: serifStyle(22, height: 1.25),
      titleLarge: serifStyle(20, weight: FontWeight.w600, height: 1.3),
      titleMedium: sansStyle(16, weight: FontWeight.w600),
      titleSmall: sansStyle(14, weight: FontWeight.w600),
      bodyLarge: sansStyle(17),
      bodyMedium: sansStyle(15),
      bodySmall: sansStyle(13, height: 1.4),
      labelLarge: sansStyle(14, weight: FontWeight.w600, spacing: 0.6),
      labelMedium: sansStyle(12, weight: FontWeight.w800, spacing: 2.4),
      labelSmall: sansStyle(11, weight: FontWeight.w600, spacing: 1.2),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.midnight,
      fontFamily: sans,
      textTheme: text,
      extensions: const [c],
      splashFactory: InkSparkle.splashFactory,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.champagne,
          foregroundColor: c.midnight,
          minimumSize: const Size(64, 56),
          padding: const EdgeInsets.symmetric(horizontal: 28),
          shape: const StadiumBorder(),
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.pearl,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          side: BorderSide(color: c.champagne.withValues(alpha: 0.45)),
          shape: const StadiumBorder(),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.champagne,
          minimumSize: const Size(48, 48),
          textStyle: text.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.ink,
        hintStyle: text.bodyLarge?.copyWith(color: c.mist),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: c.mist.withValues(alpha: 0.25)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: c.mist.withValues(alpha: 0.25)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: c.champagne, width: 1.4),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.ink,
        contentTextStyle: text.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: c.champagne.withValues(alpha: 0.3)),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.ink,
        showDragHandle: true,
        dragHandleColor: c.mist,
      ),
    );
  }
}
