import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTheme {
  const AppTheme._();

  static const String fontFamily = 'PlusJakartaSans';
  static const String displayFontFamily = 'Fraunces';

  /// The brand fonts are latin-only, so Japanese copy falls back to the
  /// platform CJK font (Droid Sans Fallback on Android/Linux, the system
  /// sans-serif everywhere else).
  static const List<String> fontFamilyFallback = [
    'Droid Sans Fallback',
    'sans-serif',
  ];

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: AppColors.forest,
      onPrimary: Colors.white,
      primaryContainer: AppColors.sage,
      onPrimaryContainer: AppColors.forestDeep,
      secondary: AppColors.lime,
      onSecondary: AppColors.forestDeep,
      tertiary: AppColors.goldPrimary,
      onTertiary: Color(0xFF231F05),
      error: AppColors.redDanger,
      onError: Colors.white,
      surface: AppColors.white,
      onSurface: AppColors.textColor,
      surfaceContainerLowest: AppColors.white,
      surfaceContainerLow: Color(0xFFFAFBF9),
      surfaceContainer: Color(0xFFF1F3EF),
      surfaceContainerHigh: AppColors.sage,
      surfaceContainerHighest: AppColors.sageDeep,
      outline: AppColors.outline,
      outlineVariant: AppColors.cardBorder,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      scaffoldBackgroundColor: AppColors.bg,
      colorScheme: scheme,
    );

    const cardRadius = 20.0;

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.bg,
        foregroundColor: AppColors.textColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
          fontWeight: FontWeight.w800,
          fontSize: 22,
          letterSpacing: -0.5,
          color: AppColors.textColor,
        ),
      ),
      cardTheme: const CardThemeData(
        color: AppColors.cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(cardRadius)),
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
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(color: AppColors.forest, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.forest,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.greyLight,
          disabledForegroundColor: AppColors.textMuted,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
            fontSize: 15,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.1,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.forest,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(0, 52),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.forest,
          backgroundColor: AppColors.sage,
          side: BorderSide.none,
          minimumSize: const Size(0, 52),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 22),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.forest,
          textStyle: const TextStyle(
            fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      chipTheme: const ChipThemeData(
        backgroundColor: AppColors.sage,
        selectedColor: AppColors.forest,
        checkmarkColor: Colors.white,
        side: BorderSide(color: Colors.transparent),
        shape: StadiumBorder(),
        labelStyle: TextStyle(
          fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.forestDeep,
        ),
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 7),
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
      fontFamilyFallback: fontFamilyFallback,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
          color: AppColors.textColor,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.forest,
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
          fontWeight: FontWeight.w600,
          fontSize: 13.5,
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? AppColors.forestDeep : Colors.white),
        trackColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? AppColors.lime : AppColors.outline),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: AppColors.forest,
        textColor: AppColors.textColor,
        contentPadding: EdgeInsets.symmetric(horizontal: 16),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 1,
      ),
      textTheme: _textTheme,
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.lime,
        linearTrackColor: AppColors.sageDeep,
      ),
      splashFactory: InkSparkle.splashFactory,
    );
  }

  // Explicit text theme: every slot carries the family, colour and weight
  // explicitly — `TextTheme.apply` silently dropped them in this SDK.
  static const TextTheme _textTheme = TextTheme(
    displayLarge: TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback, fontSize: 57, fontWeight: FontWeight.w800,
      height: 1.05, letterSpacing: -1.5, color: AppColors.textColor,
    ),
    displayMedium: TextStyle(
      fontFamily: displayFontFamily,
      fontFamilyFallback: fontFamilyFallback, fontSize: 44, fontWeight: FontWeight.w700,
      height: 1.08, letterSpacing: -1.3, color: AppColors.textColor,
    ),
    displaySmall: TextStyle(
      fontFamily: displayFontFamily,
      fontFamilyFallback: fontFamilyFallback, fontSize: 34, fontWeight: FontWeight.w600,
      height: 1.1, letterSpacing: -0.8, color: AppColors.textColor,
    ),
    headlineLarge: TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback, fontSize: 32, fontWeight: FontWeight.w800,
      height: 1.15, letterSpacing: -0.8, color: AppColors.textColor,
    ),
    headlineMedium: TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback, fontSize: 28, fontWeight: FontWeight.w800,
      height: 1.18, letterSpacing: -0.6, color: AppColors.textColor,
    ),
    headlineSmall: TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback, fontSize: 24, fontWeight: FontWeight.w800,
      height: 1.2, letterSpacing: -0.6, color: AppColors.textColor,
    ),
    titleLarge: TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback, fontSize: 20, fontWeight: FontWeight.w800,
      letterSpacing: -0.4, color: AppColors.textColor,
    ),
    titleMedium: TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback, fontSize: 15.5, fontWeight: FontWeight.w800,
      letterSpacing: -0.2, color: AppColors.textColor,
    ),
    titleSmall: TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback, fontSize: 13.5, fontWeight: FontWeight.w700,
      letterSpacing: 0.1, color: AppColors.textColor,
    ),
    bodyLarge: TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback, fontSize: 15, fontWeight: FontWeight.w500,
      height: 1.45, color: AppColors.textColor,
    ),
    bodyMedium: TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback, fontSize: 13.5, fontWeight: FontWeight.w500,
      height: 1.45, color: AppColors.textColor,
    ),
    bodySmall: TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback, fontSize: 11.5, fontWeight: FontWeight.w500,
      height: 1.4, color: AppColors.textColorLight,
    ),
    labelLarge: TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback, fontSize: 13.5, fontWeight: FontWeight.w800,
      letterSpacing: 0.1, color: AppColors.textColor,
    ),
    labelMedium: TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback, fontSize: 12.5, fontWeight: FontWeight.w700,
      letterSpacing: 0.2, color: AppColors.textColor,
    ),
    labelSmall: TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback, fontSize: 11, fontWeight: FontWeight.w700,
      letterSpacing: 0.6, color: AppColors.textColorLight,
    ),
  );
}
