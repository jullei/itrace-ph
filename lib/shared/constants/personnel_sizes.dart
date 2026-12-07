/// Spacing and sizes for the Authorized Personnel screens.
///
/// Public screens use AppConstants instead. Existing personnel screens move to
/// these values one refinement batch at a time.
abstract final class PersonnelSizes {
  // Spacing between things.
  static const double space2 = 2;
  static const double space4 = 4;
  static const double space6 = 6;
  static const double space8 = 8;
  static const double space12 = 12;
  static const double space16 = 16;
  static const double space24 = 24;

  /// Left and right edge of every screen.
  static const double screenMargin = space16;

  /// Space inside cards.
  static const double cardPadding = space12;

  /// Space between cards in a list.
  static const double listGap = space8;

  /// Space between a search box and the list below it.
  static const double belowSearch = 10;

  /// Space above and below a section heading.
  static const double sectionTop = space16;
  static const double sectionBottom = space8;

  /// Widest the content of a personnel page gets, for landscape.
  static const double maxContentWidth = 600;

  /// Widest a tab page (Home, Reports, Records, Related, Access) gets on a
  /// tablet or in a browser: the same as the Admin pages.
  static const double maxWideContentWidth = 1120;

  // Corners.
  static const double cardRadius = 14;
  static const double controlRadius = 12;

  // Tap areas.
  static const double tapTarget = 48;
  static const double tapTargetMinimum = 44;
}
