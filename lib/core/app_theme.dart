import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTheme {
  const AppTheme._();

  static const String fontFamily = 'PlusJakartaSans';
  static const String displayFontFamily = 'Lato';

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: AppColors.colorPrimary,
      onPrimary: Colors.white,
      primaryContainer: AppColors.colorPrimarySoft,
      onPrimaryContainer: AppColors.colorPrimaryDark,
      secondary: AppColors.darkGreyBlue,
      onSecondary: Colors.white,
      tertiary: AppColors.goldPrimary,
      onTertiary: Color(0xFF1E1346),
      error: AppColors.redDanger,
      onError: Colors.white,
      surface: AppColors.white,
      onSurface: AppColors.textColor,
      surfaceContainerLowest: AppColors.white,
      surfaceContainerLow: Color(0xFFFAFAFD),
      surfaceContainer: Color(0xFFF4F5FA),
      surfaceContainerHigh: Color(0xFFEDEFF5),
      surfaceContainerHighest: AppColors.greyLight,
      outline: AppColors.outline,
      outlineVariant: AppColors.cardBorder,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: AppColors.bg,
      colorScheme: scheme,
    );

    const radius = 20.0;

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.textColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontWeight: FontWeight.w800,
          fontSize: 20,
          color: AppColors.textColor,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceTint,
        hintStyle: const TextStyle(
          color: AppColors.textMuted,
          fontWeight: FontWeight.w500,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.colorPrimary, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.colorPrimary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.greyLight,
          disabledForegroundColor: AppColors.textMuted,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.darkGreyBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(0, 48),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.colorPrimaryDark,
          side: const BorderSide(color: AppColors.outline),
          minimumSize: const Size(0, 48),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.colorPrimary,
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      chipTheme: const ChipThemeData(
        backgroundColor: AppColors.surfaceTint,
        selectedColor: AppColors.colorPrimarySoft,
        checkmarkColor: AppColors.colorPrimaryDark,
        side: BorderSide(color: Colors.transparent),
        shape: StadiumBorder(),
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.textColor,
        ),
        padding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        showDragHandle: false,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: const TextStyle(
          fontFamily: fontFamily,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: AppColors.textColor,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.darkGreyBlue,
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          fontWeight: FontWeight.w600,
          fontSize: 13.5,
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected)
            ? Colors.white
            : Colors.white),
        trackColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected)
            ? AppColors.colorPrimary
            : AppColors.outline),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: AppColors.darkGrey,
        textColor: AppColors.textColor,
        contentPadding: EdgeInsets.symmetric(horizontal: 16),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 1,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.textColor,
        displayColor: AppColors.textColor,
        fontFamily: fontFamily,
      ).copyWith(
        displaySmall: const TextStyle(fontFamily: displayFontFamily, fontWeight: FontWeight.w900, fontSize: 32, letterSpacing: -0.6, height: 1.15),
        headlineSmall: const TextStyle(fontWeight: FontWeight.w800, fontSize: 24, letterSpacing: -0.4, height: 1.2),
        titleLarge: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, letterSpacing: -0.3),
        titleMedium: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, letterSpacing: -0.1),
        bodyLarge: const TextStyle(fontSize: 15, height: 1.45),
        bodyMedium: const TextStyle(fontSize: 13.5, height: 1.4),
        bodySmall: const TextStyle(fontSize: 11.5, height: 1.35, color: AppColors.textColorLight),
        labelLarge: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.colorPrimary,
        linearTrackColor: AppColors.greyLight,
      ),
      splashFactory: InkSparkle.splashFactory,
    );
  }
}
