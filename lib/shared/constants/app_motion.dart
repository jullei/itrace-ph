import 'package:flutter/animation.dart';

/// Animation timing shared by the app, so every change feels the same.
abstract final class AppMotion {
  /// Small changes: colors, borders, a selected chip or tab.
  static const Duration fast = Duration(milliseconds: 150);

  /// Content appearing or swapping: banners, messages, tab content.
  static const Duration medium = Duration(milliseconds: 250);

  /// Whole elements entering a screen.
  static const Duration slow = Duration(milliseconds: 450);

  static const Curve curve = Curves.easeOutCubic;
}
