import 'package:flutter/widgets.dart';

import '../constants/personnel_sizes.dart';
import 'app_rail.dart';

/// Keeps personnel page content at most 600 wide, centered.
///
/// Phones in portrait are narrower than this, so it changes nothing there. In
/// landscape and on wide screens it stops cards and buttons from stretching.
///
/// A [wide] page, one of the five tabs, uses the window like the Admin pages
/// once the side rail shows (tablets, browsers): its lists become grids.
/// Detail pages and forms keep the readable 600.
class PersonnelContentWidth extends StatelessWidget {
  const PersonnelContentWidth({
    super.key,
    required this.child,
    this.wide = false,
  });

  final Widget child;
  final bool wide;

  /// Space above a page: [phone] on phones (from Figma), and the same 24 as
  /// the Admin pages once the side rail shows.
  static double topPaddingOf(BuildContext context, {required double phone}) =>
      AppBreakpoints.isWide(context) ? 24 : phone;

  /// The widest the content gets in this window.
  static double maxWidthOf(BuildContext context, {bool wide = false}) =>
      wide && AppBreakpoints.isWide(context)
      ? PersonnelSizes.maxWideContentWidth
      : PersonnelSizes.maxContentWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidthOf(context, wide: wide)),
        child: child,
      ),
    );
  }
}
