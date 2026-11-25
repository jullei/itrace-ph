import 'package:flutter/material.dart';

/// Official iTrace PH colors, named after the Figma color styles.
abstract final class AppColors {
  static const Color burgundy = Color(0xFFC03C3A);
  static const Color deepBurgundy = Color(0xFF992623);
  static const Color blushPink = Color(0xFFFDCBC8);
  static const Color paleBlush = Color(0xFFFBDDDB);
  static const Color mistWhite = Color(0xFFF6F9FA);
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color textDark = Color(0xFF2B2321);
  static const Color textMuted = Color(0xFF6E6563);

  // Roles used by the theme.
  static const Color primary = burgundy;
  static const Color background = mistWhite;

  /// TEMPORARY until the Figma error screens are implemented.
  static const Color error = Color(0xFFB3261E);
}
