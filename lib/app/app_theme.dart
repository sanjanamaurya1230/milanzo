import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme {
    final scheme = ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      secondary: AppColors.gold,
      onSecondary: AppColors.plum,
      surface: AppColors.lightSurface,
      onSurface: AppColors.lightTextPrimary,
      error: AppColors.error,
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.lightBackground,
      fontFamily: AppFonts.urbanistReg,
      splashFactory: InkRipple.splashFactory,

      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        iconTheme: IconThemeData(color: AppColors.lightTextPrimary),
        titleTextStyle: TextStyle(
          fontFamily: AppFonts.urbanistSemiBold,
          fontSize: AppFontSize.xl,
          color: AppColors.lightTextPrimary,
        ),
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),

      textTheme: _textTheme(AppColors.lightTextPrimary, AppColors.lightTextSecondary),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.lg),
          elevation: 0,
          textStyle: const TextStyle(
            fontFamily: AppFonts.urbanistBold,
            fontSize: AppFontSize.lg,
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
          side: const BorderSide(color: AppColors.primary, width: 1.4),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.lg),
          textStyle: const TextStyle(
            fontFamily: AppFonts.urbanistSemiBold,
            fontSize: AppFontSize.lg,
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: const TextStyle(
            fontFamily: AppFonts.urbanistSemiBold,
            fontSize: AppFontSize.md,
          ),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.lightSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        hintStyle: const TextStyle(
          fontFamily: AppFonts.urbanistReg,
          color: AppColors.lightTextHint,
          fontSize: AppFontSize.md,
        ),
        border: OutlineInputBorder(
          borderRadius: AppRadius.lg,
          borderSide: const BorderSide(color: AppColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.lg,
          borderSide: const BorderSide(color: AppColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.lg,
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.lg,
          borderSide: const BorderSide(color: AppColors.error),
        ),
      ),

      cardTheme: CardThemeData(
        color: AppColors.lightCard,
        elevation: AppElevation.card,
        shadowColor: AppColors.shadow,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.card),
        margin: EdgeInsets.zero,
      ),

      chipTheme: ChipThemeData(
        backgroundColor: AppColors.lightSurface,
        selectedColor: AppColors.primary.withValues(alpha: 0.12),
        labelStyle: const TextStyle(
          fontFamily: AppFonts.urbanistMed,
          color: AppColors.lightTextPrimary,
          fontSize: AppFontSize.sm,
        ),
        side: const BorderSide(color: AppColors.lightBorder),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.circular),
        padding: AppPadding.chip,
      ),

      dividerTheme: const DividerThemeData(
        color: AppColors.lightDivider,
        thickness: 1,
        space: 1,
      ),

      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.lightSurface,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.lightTextHint,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),

      iconTheme: const IconThemeData(color: AppColors.lightTextPrimary),
    );
  }

  static ThemeData get darkTheme {
    final scheme = ColorScheme.dark(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      secondary: AppColors.gold,
      onSecondary: AppColors.plum,
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkTextPrimary,
      error: AppColors.error,
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.darkBackground,
      fontFamily: AppFonts.urbanistReg,
      splashFactory: InkRipple.splashFactory,

      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        iconTheme: IconThemeData(color: AppColors.darkTextPrimary),
        titleTextStyle: TextStyle(
          fontFamily: AppFonts.urbanistSemiBold,
          fontSize: AppFontSize.xl,
          color: AppColors.darkTextPrimary,
        ),
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),

      textTheme: _textTheme(AppColors.darkTextPrimary, AppColors.darkTextSecondary),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.lg),
          elevation: 0,
          textStyle: const TextStyle(
            fontFamily: AppFonts.urbanistBold,
            fontSize: AppFontSize.lg,
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryLight,
          minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
          side: const BorderSide(color: AppColors.primaryLight, width: 1.4),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.lg),
          textStyle: const TextStyle(
            fontFamily: AppFonts.urbanistSemiBold,
            fontSize: AppFontSize.lg,
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryLight,
          textStyle: const TextStyle(
            fontFamily: AppFonts.urbanistSemiBold,
            fontSize: AppFontSize.md,
          ),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        hintStyle: const TextStyle(
          fontFamily: AppFonts.urbanistReg,
          color: AppColors.darkTextHint,
          fontSize: AppFontSize.md,
        ),
        border: OutlineInputBorder(
          borderRadius: AppRadius.lg,
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.lg,
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.lg,
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.lg,
          borderSide: const BorderSide(color: AppColors.error),
        ),
      ),

      cardTheme: CardThemeData(
        color: AppColors.darkCard,
        elevation: AppElevation.card,
        shadowColor: AppColors.shadow,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.card),
        margin: EdgeInsets.zero,
      ),

      chipTheme: ChipThemeData(
        backgroundColor: AppColors.darkSurface,
        selectedColor: AppColors.primary.withValues(alpha: 0.22),
        labelStyle: const TextStyle(
          fontFamily: AppFonts.urbanistMed,
          color: AppColors.darkTextPrimary,
          fontSize: AppFontSize.sm,
        ),
        side: const BorderSide(color: AppColors.darkBorder),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.circular),
        padding: AppPadding.chip,
      ),

      dividerTheme: const DividerThemeData(
        color: AppColors.darkDivider,
        thickness: 1,
        space: 1,
      ),

      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.darkSurface,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.darkTextHint,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),

      iconTheme: const IconThemeData(color: AppColors.darkTextPrimary),
    );
  }

  static TextTheme _textTheme(Color primaryText, Color secondaryText) {
    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: AppFonts.frauncesSemiBold,
        fontSize: AppFontSize.display,
        color: primaryText,
        height: 1.15,
      ),
      displayMedium: TextStyle(
        fontFamily: AppFonts.frauncesMed,
        fontSize: AppFontSize.title,
        color: primaryText,
        height: 1.2,
      ),

      // Headlines — Urbanist bold, screen titles
      headlineLarge: TextStyle(
        fontFamily: AppFonts.urbanistExtraBold,
        fontSize: AppFontSize.heading,
        color: primaryText,
      ),
      headlineMedium: TextStyle(
        fontFamily: AppFonts.urbanistBold,
        fontSize: AppFontSize.xxl,
        color: primaryText,
      ),

      // Titles
      titleLarge: TextStyle(
        fontFamily: AppFonts.urbanistSemiBold,
        fontSize: AppFontSize.xl,
        color: primaryText,
      ),
      titleMedium: TextStyle(
        fontFamily: AppFonts.urbanistSemiBold,
        fontSize: AppFontSize.lg,
        color: primaryText,
      ),

      // Body
      bodyLarge: TextStyle(
        fontFamily: AppFonts.urbanistReg,
        fontSize: AppFontSize.lg,
        color: primaryText,
      ),
      bodyMedium: TextStyle(
        fontFamily: AppFonts.urbanistReg,
        fontSize: AppFontSize.md,
        color: secondaryText,
      ),
      bodySmall: TextStyle(
        fontFamily: AppFonts.urbanistReg,
        fontSize: AppFontSize.sm,
        color: secondaryText,
      ),

      // Labels
      labelLarge: TextStyle(
        fontFamily: AppFonts.urbanistSemiBold,
        fontSize: AppFontSize.md,
        color: primaryText,
      ),
      labelSmall: TextStyle(
        fontFamily: AppFonts.urbanistMed,
        fontSize: AppFontSize.xs,
        color: secondaryText,
      ),
    );
  }
}