import 'package:flutter/widgets.dart';

import '../constants/personnel_sizes.dart';

/// Keeps personnel page content at most 600 wide, centered.
///
/// Phones in portrait are narrower than this, so it changes nothing there. In
/// landscape and on wide screens it stops cards and buttons from stretching.
class PersonnelContentWidth extends StatelessWidget {
  const PersonnelContentWidth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: PersonnelSizes.maxContentWidth,
        ),
        child: child,
      ),
    );
  }
}
