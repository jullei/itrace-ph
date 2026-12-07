/// Screen-width rules for Slot 3. They follow the Slot 4 rules:
///  * under 600 px: phone layout with the bottom bar,
///  * 600 px and up: side rail instead of the bottom bar, wider content,
///  * 700 px and up: sections sit side by side.
///
/// Slot4Breakpoints (slot4_page.dart) could not be seen when this was
/// written, so the numbers are kept here in one place. To use Slot 4's
/// helper instead, change only the three members below.
class TrackingBreakpoints {
  TrackingBreakpoints._();

  static const double railMin = 600;
  static const double twoColumnMin = 700;

  /// Side rail instead of the bottom bar.
  static bool useRail(double width) => width >= railMin;

  /// Sections side by side.
  static bool twoColumns(double width) => width >= twoColumnMin;

  /// Widest the page content may be at [width] (the width left of the rail).
  /// [phoneMax] is AppSpacing.maxContentWidth.
  static double contentMax(double width, double phoneMax) {
    if (width >= 1000) return 1040;
    if (width >= twoColumnMin) return 920;
    if (width >= railMin) return 640 > phoneMax ? 640 : phoneMax;
    return phoneMax;
  }
}
