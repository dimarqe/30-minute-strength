import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Barebones Fitness design system — bold athletic, dark-only.
///
/// Electric lime on near-black. Bebas Neue (condensed, all-caps) carries every
/// number and headline so reps and timers read from across the room; Inter
/// handles body text. One accent, hard contrast, zero decoration for its own
/// sake.
class AppColors {
  AppColors._();

  // Brand
  static const lime = Color(0xFFD7FF3F);
  static const limeDim = Color(0xFF9DBD2A);
  static const onLime = Color(0xFF121408);

  // Ink (near-black surfaces, warm-green tinted)
  static const bg = Color(0xFF0C0D09);
  static const surface = Color(0xFF13140E);
  static const surfaceHigh = Color(0xFF1A1C13);
  static const surfaceHighest = Color(0xFF23261A);

  // Text
  static const textPrimary = Color(0xFFF4F6EC);
  static const textSecondary = Color(0xFFA5AB95);

  // Support
  static const mint = Color(0xFF8BE8CF); // rest / recovery accent
  static const mintContainer = Color(0xFF11302A);
  static const outline = Color(0xFF3B3F2C);
  static const danger = Color(0xFFFF6B6B);
}

class AppTheme {
  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: AppColors.lime,
      onPrimary: AppColors.onLime,
      primaryContainer: Color(0xFF2B3510),
      onPrimaryContainer: Color(0xFFEAFFAE),
      secondary: AppColors.textSecondary,
      onSecondary: AppColors.bg,
      tertiary: AppColors.mint,
      onTertiary: Color(0xFF06201A),
      tertiaryContainer: AppColors.mintContainer,
      onTertiaryContainer: Color(0xFFCFF7EA),
      error: AppColors.danger,
      onError: Color(0xFF2B0808),
      errorContainer: Color(0xFF3A1212),
      onErrorContainer: Color(0xFFFFD9D9),
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textSecondary,
      surfaceContainerLowest: AppColors.bg,
      surfaceContainerLow: Color(0xFF101107),
      surfaceContainer: AppColors.surface,
      surfaceContainerHigh: AppColors.surfaceHigh,
      surfaceContainerHighest: AppColors.surfaceHighest,
      outline: AppColors.outline,
      outlineVariant: Color(0xFF2A2D1E),
      inverseSurface: AppColors.textPrimary,
      onInverseSurface: AppColors.bg,
      inversePrimary: AppColors.limeDim,
    );

    final display = GoogleFonts.bebasNeue();
    final body = GoogleFonts.interTextTheme(ThemeData.dark().textTheme);

    final textTheme = body.copyWith(
      // Bebas Neue for everything huge: timers, rep counts, the base numeral.
      displayLarge: display.copyWith(
          fontSize: 104, height: 0.95, color: AppColors.textPrimary),
      displayMedium: display.copyWith(
          fontSize: 64, height: 0.95, color: AppColors.textPrimary),
      displaySmall: display.copyWith(
          fontSize: 44, height: 1.0, color: AppColors.textPrimary),
      headlineLarge: display.copyWith(
          fontSize: 36, letterSpacing: 0.5, color: AppColors.textPrimary),
      headlineMedium: display.copyWith(
          fontSize: 30, letterSpacing: 0.5, color: AppColors.textPrimary),
      headlineSmall: display.copyWith(
          fontSize: 24, letterSpacing: 0.5, color: AppColors.textPrimary),
      // Inter for readable UI text.
      titleLarge: GoogleFonts.inter(
          fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
      titleMedium: GoogleFonts.inter(
          fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
      titleSmall: GoogleFonts.inter(
          fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
      bodyLarge: GoogleFonts.inter(
          fontSize: 16, height: 1.5, color: AppColors.textPrimary),
      bodyMedium: GoogleFonts.inter(
          fontSize: 14, height: 1.45, color: AppColors.textPrimary),
      bodySmall: GoogleFonts.inter(
          fontSize: 12.5, height: 1.4, color: AppColors.textSecondary),
      labelLarge: GoogleFonts.inter(
          fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 0.3),
      labelMedium: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: AppColors.textSecondary),
      labelSmall: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
          color: AppColors.textSecondary),
    );

    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.bg,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: display.copyWith(
          fontSize: 30,
          letterSpacing: 1.2,
          color: AppColors.textPrimary,
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.surfaceHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        margin: const EdgeInsets.symmetric(vertical: 6),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.lime,
          foregroundColor: AppColors.onLime,
          minimumSize: const Size.fromHeight(58),
          textStyle: GoogleFonts.inter(
              fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 0.4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          side: const BorderSide(color: AppColors.outline, width: 1.5),
          minimumSize: const Size.fromHeight(52),
          textStyle: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.textSecondary,
          textStyle: GoogleFonts.inter(fontWeight: FontWeight.w700),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: AppColors.textPrimary),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceHigh,
        selectedColor: AppColors.lime,
        labelStyle: GoogleFonts.inter(
            fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        secondaryLabelStyle: GoogleFonts.inter(
            fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.onLime),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: const BorderSide(color: AppColors.outline),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        height: 68,
        indicatorColor: AppColors.lime,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? AppColors.onLime
                : AppColors.textSecondary,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: states.contains(WidgetState.selected)
                ? AppColors.textPrimary
                : AppColors.textSecondary,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surfaceHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        titleTextStyle: display.copyWith(
            fontSize: 26, letterSpacing: 0.5, color: AppColors.textPrimary),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceHighest,
        contentTextStyle: GoogleFonts.inter(
            fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dividerTheme: const DividerThemeData(color: Color(0xFF262A1B)),
      listTileTheme: const ListTileThemeData(iconColor: AppColors.textSecondary),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? AppColors.onLime
                : AppColors.textSecondary),
        trackColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? AppColors.lime
                : AppColors.surfaceHighest),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.lime,
        linearTrackColor: AppColors.surfaceHighest,
        circularTrackColor: AppColors.surfaceHighest,
      ),
    );
  }

  /// Dark-only app: light() mirrors dark so system settings can't produce an
  /// undesigned look.
  static ThemeData light() => dark();
}
