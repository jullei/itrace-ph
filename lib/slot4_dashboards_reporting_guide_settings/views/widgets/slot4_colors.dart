import 'package:flutter/material.dart';

/// Colors of the Slot 4 Figma screens that have no color style name in
/// Figma. Named colors (Burgundy, Pale Blush, ...) come from AppColors.
abstract final class Slot4Colors {
  /// Card borders and dividers.
  static const Color line = Color(0xFFECE9E8);

  /// Chevrons and other faint icons.
  static const Color subtle = Color(0xFFA39B99);

  /// The Action Needed banner.
  static const Color infoTint = Color(0xFFE1ECFA);
  static const Color info = Color(0xFF1F4C8F);

  /// The Continue Your Draft card.
  static const Color draftTint = Color(0xFFFDEBDC);
  static const Color draft = Color(0xFFB4500F);
  static const Color draftBorder = Color(0xFFF3C2BF);

  /// The shield behind "Report Now".
  static const Color heroIconTint = Color(0xFFF7C9C6);

  /// Placeholders for counts that have not loaded.
  static const Color hiddenCount = Color(0xFFE6E2E1);
}
