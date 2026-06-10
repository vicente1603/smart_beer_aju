import 'package:smart_beer_aju/src/core/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.slate50,
      textTheme: GoogleFonts.plusJakartaSansTextTheme(),
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.amber500,
        primary: AppColors.amber500,
        secondary: AppColors.amber400,
        surface: AppColors.white,
        onSurface: AppColors.slate800,
        error: AppColors.red600,
        onError: AppColors.white,
        errorContainer: AppColors.red50,
        onErrorContainer: AppColors.red700,
        brightness: Brightness.light,
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.amber500,
        selectionColor: AppColors.selectionLight,
        selectionHandleColor: AppColors.amber600,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.slate200,
        thickness: 1.0,
      ),
    );
  }

  static ThemeData get dark {
    final baseDark = ThemeData.dark();
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.black,
      textTheme: GoogleFonts.plusJakartaSansTextTheme(
        baseDark.textTheme,
      ).apply(bodyColor: AppColors.slate300, displayColor: AppColors.white),
      colorScheme: const ColorScheme.dark(
        primary: AppColors.amber500,
        secondary: AppColors.amber600,
        surface: AppColors.zinc950,
        onSurface: AppColors.white,
        onSurfaceVariant: AppColors.amber400,
        onPrimary: AppColors.black,
        error: AppColors.red600,
        onError: AppColors.white,
        errorContainer: AppColors.red950,
        onErrorContainer: AppColors.red500,
        brightness: Brightness.dark,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.black,
        surfaceTintColor: AppColors.transparent,
        elevation: 0.0,
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.amber500,
        selectionColor: AppColors.selectionDark,
        selectionHandleColor: AppColors.amber500,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.zinc900,
        thickness: 1.0,
      ),
      cardTheme: CardThemeData(
        color: AppColors.zinc950,
        elevation: 0.0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24.0),
          side: const BorderSide(color: AppColors.zinc900, width: 1.0),
        ),
      ),
    );
  }
}
