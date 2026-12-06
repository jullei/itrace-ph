import 'package:flutter/material.dart';

/// Official iTrace PH colors, named after the Figma color styles.
abstract final class AppColors {
  static const Color burgundy = Color(0xFFC03C3A);
  static const Color deepBurgundy = Color(0xFF992623);
  static const Color coralRed = Color(0xFFF86262);
  static const Color blushPink = Color(0xFFFDCBC8);
  static const Color paleBlush = Color(0xFFFBDDDB);
  static const Color mistWhite = Color(0xFFF6F9FA);
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color textDark = Color(0xFF2B2321);
  static const Color textMuted = Color(0xFF6E6563);

  static const Color softGrey = Color(0xFFEEEDEB);
  static const Color warmGrey = Color(0xFFC8C3C2);
  static const Color cream = Color(0xFFFEF7E1);
  static const Color successGreen = Color(0xFF2E6B3E);
  static const Color successTint = Color(0xFFE4F2E7);
  static const Color warningText = Color(0xFF8A6412);

  // "Submitted" status pill. These have no color style name in Figma.
  static const Color statusNewBackground = Color(0xFFFFEBD9);
  static const Color statusNewText = Color(0xFFA3460A);

  // Figma 5.12 permission lists. No color style names in Figma.
  static const Color allowedText = Color(0xFF2E7A3E);
  static const Color allowedTint = Color(0xFFDDEFE0);
  static const Color restrictedText = Color(0xFF7D7371);

  // "Needs More Information" status. No color style name in Figma.
  static const Color statusInfoBackground = Color(0xFFE3EEFB);
  static const Color statusInfoText = Color(0xFF1F4E8C);

  // Slot 1 (Main Figma). No color style names in Figma.
  /// Disabled text on the Resend button and the SMS / email switch.
  static const Color stoneGrey = Color(0xFF8F8684);

  /// Splash gradient, end color.
  static const Color splashDark = Color(0xFF5E1514);

  // Roles used by the theme.
  static const Color primary = burgundy;
  static const Color background = mistWhite;

  /// TEMPORARY until the Figma error screens are implemented.
  static const Color error = Color(0xFFB3261E);
}
