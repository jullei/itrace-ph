import 'dart:ui';

/// Colors of the revised hi-fi (HIFI_SPEC.md) that the shared theme does not
/// have yet. Every other color comes from AppColors.
abstract final class HifiColors {
  /// Note box under the evidence list (5.4).
  static const Color noteBox = Color(0xFFF1EFEE);

  /// Disabled button label (the disabled fill is AppColors.softGrey).
  static const Color disabledText = Color(0xFFA59D9B);

  /// Checked checklist row (5.5).
  static const Color checkedFill = Color(0xFFFDF1F0);
  static const Color checkedBorder = Color(0xFFF3C4C1);

  /// Evidence thumbnail placeholder (5.3).
  static const Color thumbnail = Color(0xFFF6F1F0);

  /// Info banner (5.5).
  static const Color infoBackground = Color(0xFFE3EEFB);
  static const Color infoText = Color(0xFF1F4E8C);
}
