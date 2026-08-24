// lib/theme/app_theme.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const Color background = Color(0xFF080C15);
  static const Color surface = Color(0xFF0C1220);
  static const Color card = Color(0xFF111A2C);
  static const Color elevated = Color(0xFF17213A);
  static const Color border = Color(0xFF22304A);
  static const Color primary = Color(0xFF22C58B);
  static const Color primaryDark = Color(0xFF118A5C);
  static const Color primarySurface = Color(0xFF103B2D);
  static const Color warning = Color(0xFFF0A93B);
  static const Color danger = Color(0xFFF0564F);
  static const Color textPrimary = Color(0xFFF3F6FB);
  static const Color textSecondary = Color(0xFF8D9AB4);
  static const Color textMuted = Color(0xFF5C6A85);
  static const Color safe = Color(0xFF22C58B);
  static const Color moderate = Color(0xFFF0A93B);
  static const Color unsafe = Color(0xFFF0564F);
  static const Color starColor = Color(0xFF22C58B);
  static const Color starInactive = Color(0xFF33415E);

  static const Color cardLight = Color(0xFF111A2C);
  static const Color divider = Color(0xFF22304A);
  static const Color dividerLight = Color(0xFF22304A);
  static const Color cardBg = card;
  static const Color textHint = textMuted;
  static const Color textHintLight = textSecondary;
  static const Color textPrimaryLight = textPrimary;
  static const Color textSecondaryLight = textSecondary;
  static const Color surfaceLight = elevated;
}

class AppRadii {
  static const double sm = 10.0;
  static const double md = 12.0;
  static const double lg = 18.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
}

class AppSpacing {
  static const double xs = 8.0;
  static const double sm = 12.0;
  static const double md = 16.0;
  static const double lg = 20.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;
}

class AppTextStyles {
  static TextStyle get heading => GoogleFonts.plusJakartaSans(
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      );

  static TextStyle get body => GoogleFonts.inter(
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
      );

  static TextStyle get bodyMono => GoogleFonts.jetBrainsMono(
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      );

  static TextStyle get caption => GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: AppColors.textMuted,
      );

  static TextTheme get textTheme => TextTheme(
        displayLarge: heading.copyWith(fontSize: 32),
        displayMedium: heading.copyWith(fontSize: 28),
        titleLarge: heading.copyWith(fontSize: 20),
        titleMedium: heading.copyWith(fontSize: 16),
        titleSmall: heading.copyWith(fontSize: 14),
        bodyLarge: body.copyWith(fontSize: 16),
        bodyMedium: body.copyWith(fontSize: 14),
        bodySmall: body.copyWith(fontSize: 12),
        labelMedium: body.copyWith(fontSize: 12),
      );
}

class AppTheme {
  static ThemeData get darkTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.dark,
          background: AppColors.background,
          surface: AppColors.surface,
          onSurface: AppColors.textPrimary,
          primary: AppColors.primary,
          onPrimary: AppColors.textPrimary,
          secondary: AppColors.primary,
          onSecondary: AppColors.textPrimary,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          centerTitle: false,
          surfaceTintColor: Colors.transparent,
          titleTextStyle: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            fontFamily: 'PlusJakartaSans',
          ),
          iconTheme: IconThemeData(color: AppColors.textPrimary),
        ),
        textTheme: AppTextStyles.textTheme,
        cardTheme: CardThemeData(
          elevation: 0,
          color: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.lg),
            side: const BorderSide(color: AppColors.border, width: 1),
          ),
          margin: EdgeInsets.zero,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 0,
            foregroundColor: AppColors.textPrimary,
            backgroundColor: AppColors.primary,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            textStyle: AppTextStyles.heading.copyWith(fontSize: 14),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.textPrimary,
            side: const BorderSide(color: AppColors.border),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            textStyle: AppTextStyles.body.copyWith(fontSize: 14),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.elevated,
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
            borderSide: const BorderSide(color: AppColors.primary),
          ),
          hintStyle: AppTextStyles.body.copyWith(color: AppColors.textMuted),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        ),
        chipTheme: const ChipThemeData(
          shape: StadiumBorder(side: BorderSide(color: AppColors.border)),
          backgroundColor: AppColors.elevated,
          selectedColor: AppColors.primarySurface,
          labelStyle: TextStyle(color: AppColors.textPrimary),
          secondaryLabelStyle: TextStyle(color: AppColors.textPrimary),
          side: BorderSide(color: AppColors.border),
        ),
        dividerTheme: const DividerThemeData(color: AppColors.border),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: AppColors.surface,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.textSecondary,
          type: BottomNavigationBarType.fixed,
          elevation: 0,
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      );

  static ThemeData get lightTheme => darkTheme;
}
