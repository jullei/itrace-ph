import 'package:flutter/material.dart';

import '../shared/constants/app_motion.dart';

/// How pages open in a browser or desktop window: the new page fades in and
/// rises a little, instead of a whole-window slide. iPhone keeps its own
/// slide and swipe-back, and Android its own transition.
abstract final class AppPageTransitions {
  static final PageTransitionsTheme theme = PageTransitionsTheme(
    builders: {
      // Flutter's own choice for every other platform (iPhone, Android).
      ...const PageTransitionsTheme().builders,
      TargetPlatform.macOS: const SoftPageTransitionsBuilder(),
      TargetPlatform.windows: const SoftPageTransitionsBuilder(),
      TargetPlatform.linux: const SoftPageTransitionsBuilder(),
    },
  );
}

/// A short fade with a small rise. The fade finishes early, so the old and
/// new pages are seen together only briefly.
class SoftPageTransitionsBuilder extends PageTransitionsBuilder {
  const SoftPageTransitionsBuilder();

  static final Animatable<double> _fade = CurveTween(
    curve: const Interval(0, 0.6, curve: Curves.easeOut),
  );

  static final Animatable<Offset> _rise = Tween<Offset>(
    begin: const Offset(0, 0.02),
    end: Offset.zero,
  ).chain(CurveTween(curve: AppMotion.curve));

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // "Reduce motion" in the device settings: pages simply appear.
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return child;
    return FadeTransition(
      opacity: animation.drive(_fade),
      child: SlideTransition(position: animation.drive(_rise), child: child),
    );
  }
}
