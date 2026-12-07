import 'package:flutter/material.dart';

import '../shared/constants/app_colors.dart';
import '../shared/constants/app_spacing.dart';
import '../shared/constants/app_text_styles.dart';
import '../shared/constants/app_type.dart';
import 'app_page_transitions.dart';

/// Combines colors and typography into one theme for the whole app.
abstract final class AppTheme {
  static final RoundedRectangleBorder _buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadii.md),
  );
  static const Size _buttonSize = Size.fromHeight(AppSizes.button);

  static final ThemeData light = ThemeData(
    fontFamily: AppTextStyles.fontFamily,
    scaffoldBackgroundColor: AppColors.background,
    pageTransitionsTheme: AppPageTransitions.theme,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      surface: AppColors.background,
      error: AppColors.error,
    ),
    textTheme: const TextTheme(
      headlineSmall: AppTextStyles.heading,
      titleMedium: AppTextStyles.title,
      bodyLarge: AppTextStyles.body,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.textDark,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      // A thin shadow appears once the page scrolls under the bar.
      scrolledUnderElevation: 1,
      shadowColor: Color(0x1A2B2321),
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontFamily: AppTextStyles.fontFamily,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        height: 24 / 18,
        color: AppColors.textDark,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: _buttonSize,
        // Without this, web and desktop make buttons shorter.
        visualDensity: VisualDensity.standard,
        shape: _buttonShape,
        textStyle: AppType.button,
        disabledBackgroundColor: AppColors.softGrey,
        disabledForegroundColor: AppColors.stoneGrey,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: _buttonSize,
        visualDensity: VisualDensity.standard,
        shape: _buttonShape,
        backgroundColor: AppColors.pureWhite,
        foregroundColor: AppColors.primary,
        side: const BorderSide(
          color: AppColors.primary,
          width: AppStroke.thick,
        ),
        textStyle: AppType.button,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.textDark,
      contentTextStyle: AppType.body.copyWith(color: AppColors.pureWhite),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.xs),
      ),
      side: const BorderSide(color: AppColors.warmGrey, width: AppStroke.thick),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
  );
}
