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

  // Public Dashboard.
  static const TextStyle brand = TextStyle(
    fontFamily: fontFamily,
    fontSize: 17.935,
    fontWeight: FontWeight.w700,
    height: 22 / 17.935,
    letterSpacing: 0,
  );
  static const TextStyle pageTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 17.935,
    fontWeight: FontWeight.w700,
    height: 22.155 / 17.935,
    letterSpacing: 0,
  );
  static const TextStyle bannerTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18.99,
    fontWeight: FontWeight.w700,
    height: 23.21 / 18.99,
    letterSpacing: 0,
  );
  static const TextStyle sectionTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15.825,
    fontWeight: FontWeight.w700,
    height: 18.99 / 15.825,
    letterSpacing: 0,
  );
  static const TextStyle buttonSmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13.715,
    fontWeight: FontWeight.w700,
    height: 16.88 / 13.715,
    letterSpacing: 0,
  );
  static const TextStyle bodyStrong = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13.715,
    fontWeight: FontWeight.w600,
    height: 16.88 / 13.715,
    letterSpacing: 0,
  );
  static const TextStyle cardTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14.77,
    fontWeight: FontWeight.w600,
    height: 17.935 / 14.77,
    letterSpacing: 0,
  );
  static const TextStyle input = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14.77,
    height: 17.935 / 14.77,
    letterSpacing: 0,
  );
  static const TextStyle small = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12.66,
    height: 15.825 / 12.66,
    letterSpacing: 0,
  );
  static const TextStyle smallStrong = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12.66,
    fontWeight: FontWeight.w600,
    height: 15.825 / 12.66,
    letterSpacing: 0,
  );
  static const TextStyle tag = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11.605,
    fontWeight: FontWeight.w600,
    height: 13.715 / 11.605,
    letterSpacing: 0,
  );
  static const TextStyle navLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11,
    height: 13 / 11,
    letterSpacing: 0,
  );

  // Personnel screens.
  static const TextStyle avatar = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 18 / 15,
    letterSpacing: 0,
  );
  static const TextStyle itemTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 17 / 14,
    letterSpacing: 0,
  );
  static const TextStyle meta = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    height: 16.8 / 12,
    letterSpacing: 0,
  );
  static const TextStyle actionLink = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 15 / 12,
    letterSpacing: 0,
  );
  static const TextStyle personnelTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 24 / 20,
    letterSpacing: 0,
  );
  static const TextStyle searchInput = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 17 / 14,
    letterSpacing: 0,
  );
  static const TextStyle detailTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 19 / 16,
    letterSpacing: 0,
  );
  static const TextStyle description = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    height: 19.5 / 13,
    letterSpacing: 0,
  );
  static const TextStyle personnelButton = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 18 / 15,
    letterSpacing: 0,
  );
  static const TextStyle fileName = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 16 / 13,
    letterSpacing: 0,
  );
}
