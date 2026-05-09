import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Light-mode design tokens for the app.
/// All screens should use these instead of hardcoded colors.
class AppColors {
  // Backgrounds (page gradient + scaffold)
  static const bgGradientTop = Color(0xFFE3F2FD);
  static const bgGradientBottom = Color(0xFFB3E5FC);
  static const scaffold = Color(0xFFEAF6FF);

  // Surfaces (cards, sheets, dialogs)
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFF5F9FC);
  static const cardBg = Color(0xFFFFFFFF);

  // Brand
  static const primary = Color(0xFF0288D1);
  static const primaryDark = Color(0xFF01579B);
  static const accent = Color(0xFF4FC3F7);

  // Text
  static const textPrimary = Color(0xFF0A2540);
  static const textSecondary = Color(0xFF496789);
  static const textMuted = Color(0xFF7A93B0);
  static const textInverse = Color(0xFFFFFFFF);

  // Borders / dividers / shadows
  static const border = Color(0xFFB3D9F2);
  static const divider = Color(0xFFE1ECF4);
  static const shadow = Color(0x1A0288D1);

  // Status
  static const success = Color(0xFF2E7D32);
  static const warning = Color(0xFFE65100);
  static const danger = Color(0xFFC62828);
  static const error = Color(0xFFC62828);

  // Gamification
  static const xpGold = Color(0xFFB8860B);
  static const xpGoldLight = Color(0xFFFFD54F);
  static const streakFire = Color(0xFFFF7043);
  static const badgeGlow = Color(0xFFFFD54F);

  // Subject palette (kept bright + friendly)
  static const mathBlue = Color(0xFF4FC3F7);
  static const chemOrange = Color(0xFFFFB74D);
  static const bioGreen = Color(0xFF81C784);
  static const earthPurple = Color(0xFFCE93D8);

  // Backwards-compat aliases (kept so unmigrated screens keep compiling).
  // New code must NOT use these.
  static const cyan = primary;
  static const background1 = scaffold;
  static const background2 = scaffold;
  static const background3 = surfaceMuted;
  static const gradientDark1 = bgGradientTop;
  static const gradientDark2 = bgGradientBottom;
  static const lightBackground1 = scaffold;
  static const lightBackground2 = surface;
  static const lightSurface = surfaceMuted;
  static const lightPrimary = primary;
  static const lightCardBg = cardBg;
  static const lightTextPrimary = textPrimary;
  static const lightTextSecondary = textSecondary;

  static Color subjectColor(String subjectId) {
    switch (subjectId) {
      case 'pre_calculus':
        return mathBlue;
      case 'gen_chem':
        return chemOrange;
      case 'gen_bio':
        return bioGreen;
      case 'earth_sci':
        return earthPurple;
      default:
        return primary;
    }
  }
}

class AppRadii {
  static const sm = 10.0;
  static const md = 14.0;
  static const lg = 18.0;
  static const xl = 24.0;
}

class AppShadows {
  static const card = [
    BoxShadow(color: AppColors.shadow, blurRadius: 14, offset: Offset(0, 4)),
  ];
  static const subtle = [
    BoxShadow(color: AppColors.shadow, blurRadius: 8, offset: Offset(0, 2)),
  ];
}

ThemeData metacogniLightTheme() {
  final base = ThemeData.light();
  final scheme = const ColorScheme.light(
    primary: AppColors.primary,
    onPrimary: AppColors.textInverse,
    secondary: AppColors.accent,
    onSecondary: AppColors.textPrimary,
    surface: AppColors.surface,
    onSurface: AppColors.textPrimary,
    error: AppColors.error,
  );

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.scaffold,
    colorScheme: scheme,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: AppColors.textPrimary,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      elevation: 0,
      titleTextStyle: GoogleFonts.poppins(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
        letterSpacing: 1.2,
      ),
      iconTheme: const IconThemeData(color: AppColors.primary),
    ),
    textTheme: GoogleFonts.poppinsTextTheme(base.textTheme).apply(
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    ),
    iconTheme: const IconThemeData(color: AppColors.primary),
    dividerColor: AppColors.divider,
    cardTheme: CardThemeData(
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textInverse,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 22),
        textStyle: GoogleFonts.poppins(
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.primary, width: 1.4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 18),
        textStyle: GoogleFonts.poppins(
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      hintStyle: const TextStyle(color: AppColors.textMuted),
      labelStyle: const TextStyle(color: AppColors.textSecondary),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 14,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.primary,
      linearTrackColor: AppColors.divider,
      linearMinHeight: 6,
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: AppColors.primary,
      thumbColor: AppColors.primary,
      inactiveTrackColor: AppColors.divider,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return AppColors.primary;
        return Colors.grey.shade400;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppColors.primary.withValues(alpha: 0.4);
        }
        return Colors.grey.shade300;
      }),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.lg),
      ),
      titleTextStyle: GoogleFonts.poppins(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w700,
        fontSize: 18,
      ),
      contentTextStyle: GoogleFonts.poppins(
        color: AppColors.textSecondary,
        fontSize: 14,
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.surface,
      selectedItemColor: AppColors.primary,
      unselectedItemColor: AppColors.textMuted,
      type: BottomNavigationBarType.fixed,
      elevation: 0,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.textPrimary,
      contentTextStyle: const TextStyle(color: Colors.white),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      behavior: SnackBarBehavior.floating,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surfaceMuted,
      selectedColor: AppColors.primary.withValues(alpha: 0.18),
      labelStyle: const TextStyle(color: AppColors.textPrimary),
      side: const BorderSide(color: AppColors.border),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.sm),
      ),
    ),
  );
}

/// Kept as an alias so any leftover `metacogniTheme()` callers still compile —
/// the app is light-only now.
ThemeData metacogniTheme() => metacogniLightTheme();
