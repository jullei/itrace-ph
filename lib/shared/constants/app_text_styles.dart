import 'package:flutter/material.dart';

/// Text styles from Figma (Inter). Colors are set where the style is used.
///
/// In Flutter, `height` is a multiplier: Figma line height / font size.
abstract final class AppTextStyles {
  static const String fontFamily = 'Inter';

  static const TextStyle display = TextStyle(
    fontFamily: fontFamily,
    fontSize: 29.54,
    fontWeight: FontWeight.w700,
    height: 36 / 29.54,
    letterSpacing: 0,
  );
  static const TextStyle heading = TextStyle(
    fontFamily: fontFamily,
    fontSize: 23.21,
    fontWeight: FontWeight.w700,
    height: 28.485 / 23.21,
    letterSpacing: 0,
  );
  static const TextStyle title = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18.99,
    fontWeight: FontWeight.w700,
    height: 23 / 18.99,
    letterSpacing: 0,
  );
  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13.715,
    height: 16.88 / 13.715,
    letterSpacing: 0,
  );
  static const TextStyle link = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13.715,
    fontWeight: FontWeight.w600,
    height: 17 / 13.715,
    letterSpacing: 0,
  );
  static const TextStyle label = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12.66,
    fontWeight: FontWeight.w600,
    height: 15 / 12.66,
    letterSpacing: 0,
  );
  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11.605,
    height: 13.715 / 11.605,
    letterSpacing: 0,
  );
  static const TextStyle button = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 18.99 / 15,
    letterSpacing: 0,
  );
}
