/// Spacing, sizes and corner radii of the app's design system.
///
/// Taken from Figma Main, rounded to whole pixels on a 4 px grid. The Slot 1
/// frames are drawn at 1.055 × scale (for example 21.1 = 20 × 1.055), so
/// their values are divided back first; the personnel frames already use
/// these numbers. Use these names instead of raw numbers in new screens.
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 40;

  /// Space between the screen edge and the content.
  static const double page = 20;

  /// Content stops growing at this width on tablets and in landscape, and
  /// stays centered.
  static const double maxContentWidth = 560;

  /// Wider pages can use two balanced columns without stretching cards.
  static const double maxWideContentWidth = 1100;
}

/// Heights of controls. Buttons and fields are at least 48 tall so they are
/// easy to tap.
abstract final class AppSizes {
  static const double button = 52;
  static const double buttonSmall = 44;
  static const double field = 48;
  static const double iconTile = 40;
  static const double icon = 22;
  static const double iconSmall = 18;
  static const double hero = 96;
}

/// Corner radii.
abstract final class AppRadii {
  static const double xs = 6;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
}

/// Border widths.
abstract final class AppStroke {
  static const double thin = 1;
  static const double thick = 1.5;
}
