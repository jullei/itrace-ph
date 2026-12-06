import 'package:flutter/widgets.dart';

import 'app_text_styles.dart';

/// The app's type scale (Inter), from Figma Main rounded to whole pixels.
///
/// Each style keeps the size the text has in the 390 px Figma frames, with a
/// line height that reads comfortably on a phone. Colors are set where the
/// style is used.
abstract final class AppType {
  static const String _font = AppTextStyles.fontFamily;

  /// Page headings: "Welcome back", "Join iTracePH", "Explore".
  static const TextStyle headline = TextStyle(
    fontFamily: _font,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 30 / 24,
    letterSpacing: -0.2,
  );

  /// Large titles inside cards, such as the Report banner.
  static const TextStyle title = TextStyle(
    fontFamily: _font,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 26 / 20,
    letterSpacing: -0.1,
  );

  /// The app name and the title in the top bar.
  static const TextStyle titleSmall = TextStyle(
    fontFamily: _font,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    height: 24 / 18,
    letterSpacing: 0,
  );

  /// Section titles: "Explore", "Latest scam alerts".
  static const TextStyle section = TextStyle(
    fontFamily: _font,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 22 / 16,
    letterSpacing: 0,
  );

  static const TextStyle body = TextStyle(
    fontFamily: _font,
    fontSize: 14,
    height: 20 / 14,
    letterSpacing: 0,
  );

  /// Card titles, row titles and text links.
  static const TextStyle bodyStrong = TextStyle(
    fontFamily: _font,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 20 / 14,
    letterSpacing: 0,
  );

  /// Text typed into a field.
  static const TextStyle input = TextStyle(
    fontFamily: _font,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 20 / 15,
    letterSpacing: 0,
  );

  /// Field labels, chips, tabs and tile labels.
  static const TextStyle label = TextStyle(
    fontFamily: _font,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 18 / 13,
    letterSpacing: 0,
  );

  /// Secondary text: summaries, step descriptions, notices.
  static const TextStyle small = TextStyle(
    fontFamily: _font,
    fontSize: 13,
    height: 18 / 13,
    letterSpacing: 0,
  );

  /// Helper and error text, rules and meta lines.
  static const TextStyle caption = TextStyle(
    fontFamily: _font,
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0,
  );

  /// Tags and other short emphasized captions.
  static const TextStyle captionStrong = TextStyle(
    fontFamily: _font,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 16 / 12,
    letterSpacing: 0,
  );

  static const TextStyle button = TextStyle(
    fontFamily: _font,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 20 / 15,
    letterSpacing: 0,
  );

  /// Labels in the bottom navigation.
  static const TextStyle nav = TextStyle(
    fontFamily: _font,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 14 / 11,
    letterSpacing: 0,
  );

  /// One digit of a verification code.
  static const TextStyle codeDigit = TextStyle(
    fontFamily: _font,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 28 / 22,
    letterSpacing: 0,
  );

  /// The lockout countdown.
  static const TextStyle countdown = TextStyle(
    fontFamily: _font,
    fontSize: 36,
    fontWeight: FontWeight.w700,
    height: 44 / 36,
    letterSpacing: 0,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  // Splash.
  static const TextStyle splashMark = TextStyle(
    fontFamily: _font,
    fontSize: 44,
    fontWeight: FontWeight.w800,
    height: 1,
    letterSpacing: -1,
  );
  static const TextStyle splashWordmark = TextStyle(
    fontFamily: _font,
    fontSize: 40,
    fontWeight: FontWeight.w800,
    height: 48 / 40,
    letterSpacing: -0.5,
  );
  static const TextStyle splashTagline = TextStyle(
    fontFamily: _font,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 20 / 15,
    letterSpacing: 0.2,
  );
  static const TextStyle splashFooter = TextStyle(
    fontFamily: _font,
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0,
  );
}
