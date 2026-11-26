import 'package:flutter/painting.dart';

import 'app_text_styles.dart';

/// Text roles for the Authorized Personnel screens. Colors are set where the
/// style is used.
///
/// Public screens use AppTextStyles directly. Existing personnel screens move
/// to these roles one refinement batch at a time.
abstract final class PersonnelTextStyles {
  static const TextStyle pageTitle = AppTextStyles.personnelTitle;
  static const TextStyle barTitle = AppTextStyles.detailTitle;
  static const TextStyle sectionHeading = AppTextStyles.itemTitle;
  static const TextStyle meta = AppTextStyles.meta;

  static const TextStyle cardTitle = TextStyle(
    fontFamily: AppTextStyles.fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 18 / 15,
    letterSpacing: 0,
  );

  static const TextStyle body = TextStyle(
    fontFamily: AppTextStyles.fontFamily,
    fontSize: 14,
    height: 20 / 14,
    letterSpacing: 0,
  );

  /// Incident numbers, report references and dates.
  static const TextStyle identifier = TextStyle(
    fontFamily: AppTextStyles.fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 16.8 / 12,
    letterSpacing: 0,
  );

  static const TextStyle action = TextStyle(
    fontFamily: AppTextStyles.fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 16 / 13,
    letterSpacing: 0,
  );

  /// Status and info pills. Figma: 12 px semibold, 15 line height.
  static const TextStyle pill = TextStyle(
    fontFamily: AppTextStyles.fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 15 / 12,
    letterSpacing: 0,
  );
}
