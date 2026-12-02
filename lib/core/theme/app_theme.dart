import 'package:flutter/material.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';

/// Design system theme derived from `SevaNest-Worker-App/src/index.css`.
///
/// Navy carries primary actions and focus; teal carries verification,
/// progress and secondary interactive states. Inter is the app typeface and
/// Source Serif 4 is used for display accents.
abstract final class AppTheme {
  static const String sans = 'Inter';
  static const String serif = 'Source Serif 4';

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.navy,
      primary: AppColors.navy,
      secondary: AppColors.teal,
      surface: AppColors.surface,
      error: AppColors.danger,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: sans,
      scaffoldBackgroundColor: AppColors.canvas,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );

    return base.copyWith(
      textTheme: base.textTheme
          .apply(
            fontFamily: sans,
            bodyColor: AppColors.textBody,
            displayColor: AppColors.navy,
          )
          .copyWith(
            displayLarge: const TextStyle(
              fontFamily: serif,
              fontSize: 36,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
              height: 1.1,
            ),
            displayMedium: const TextStyle(
              fontFamily: serif,
              fontSize: 30,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
              height: 1.12,
            ),
            headlineLarge: const TextStyle(
              fontFamily: sans,
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
              height: 1.14,
              letterSpacing: -0.4,
            ),
            headlineMedium: const TextStyle(
              fontFamily: sans,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
              height: 1.18,
              letterSpacing: -0.3,
            ),
            titleLarge: const TextStyle(
              fontFamily: sans,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
            titleMedium: const TextStyle(
              fontFamily: sans,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
            bodyLarge: const TextStyle(
              fontFamily: sans,
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: AppColors.textBody,
              height: 1.45,
            ),
            bodyMedium: const TextStyle(
              fontFamily: sans,
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textBody,
              height: 1.4,
            ),
            bodySmall: const TextStyle(
              fontFamily: sans,
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
              height: 1.35,
            ),
            labelLarge: const TextStyle(
              fontFamily: sans,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        hintStyle: const TextStyle(
          fontFamily: sans,
          fontSize: 14,
          color: AppColors.textMuted,
        ),
        errorMaxLines: 3,
        errorStyle: const TextStyle(
          fontFamily: sans,
          fontSize: 12,
          height: 1.3,
          color: AppColors.danger,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.navy, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.4),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.6),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.navy,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(64, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: const TextStyle(
            fontFamily: sans,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy,
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          side: const BorderSide(color: AppColors.borderLight, width: 1.4),
          textStyle: const TextStyle(
            fontFamily: sans,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.tealInk,
          textStyle: const TextStyle(
            fontFamily: sans,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.navy,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: sans,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.navy,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.borderLight),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titleTextStyle: const TextStyle(
          fontFamily: sans,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.textHeadline,
        ),
        contentTextStyle: const TextStyle(
          fontFamily: sans,
          fontSize: 14,
          color: AppColors.textBody,
          height: 1.45,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        contentTextStyle: const TextStyle(
          fontFamily: sans,
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      chipTheme: base.chipTheme.copyWith(
        labelStyle: const TextStyle(
          fontFamily: sans,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.navy,
        ),
      ),
      dividerColor: AppColors.borderLight,
    );
  }
}
