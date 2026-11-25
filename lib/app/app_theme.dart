import 'package:flutter/material.dart';

import '../shared/constants/app_constants.dart';
import '../shared/constants/app_colors.dart';
import '../shared/constants/app_text_styles.dart';

/// Combines colors and typography into one theme for the whole app.
abstract final class AppTheme {
  static final RoundedRectangleBorder _buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppConstants.buttonRadius),
  );
  static const Size _buttonSize = Size.fromHeight(AppConstants.buttonHeight);

  static final ThemeData light = ThemeData(
    fontFamily: AppTextStyles.fontFamily,
    scaffoldBackgroundColor: AppColors.background,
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
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: _buttonSize,
        // Without this, web and desktop make buttons shorter than in Figma.
        visualDensity: VisualDensity.standard,
        shape: _buttonShape,
        textStyle: AppTextStyles.button,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: _buttonSize,
        visualDensity: VisualDensity.standard,
        shape: _buttonShape,
        backgroundColor: AppColors.pureWhite,
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.primary, width: 1.582),
        textStyle: AppTextStyles.button,
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
  );
}
