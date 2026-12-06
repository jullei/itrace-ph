import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_type.dart';
import '../controllers/splash_controller.dart';
import 'widgets/splash_network.dart';

/// Figma 1.1.1 Splash.
///
/// The background fills any screen, the logo and name stay centered, and
/// they animate in while the app gets ready. On short screens (landscape)
/// the centered part shrinks to fit.
class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView>
    with SingleTickerProviderStateMixin {
  late final SplashController _controller;
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();

  @override
  void initState() {
    super.initState();
    _controller = SplashController(Navigator.of(context))..start();
  }

  @override
  void dispose() {
    _controller.dispose();
    _entrance.dispose();
    super.dispose();
  }

  /// [_entrance] limited to [start]–[end], eased.
  Animation<double> _part(
    double start,
    double end, [
    Curve curve = Curves.easeOutCubic,
  ]) {
    return CurvedAnimation(
      parent: _entrance,
      curve: Interval(start, end, curve: curve),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Animation<double> logo = _part(0, 0.55, Curves.easeOutBack);
    final Animation<double> logoFade = _part(0, 0.35);
    final Animation<double> rings = _part(0.15, 0.7);
    final Animation<double> name = _part(0.3, 0.75);
    final Animation<double> tagline = _part(0.45, 0.9);
    final Animation<double> trace = _part(0.4, 1);

    // White status bar icons on the dark red background.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: _page(logo, logoFade, rings, name, tagline, trace),
    );
  }

  Widget _page(
    Animation<double> logo,
    Animation<double> logoFade,
    Animation<double> rings,
    Animation<double> name,
    Animation<double> tagline,
    Animation<double> trace,
  ) {
    return Scaffold(
      backgroundColor: AppColors.deepBurgundy,
      body: Semantics(
        label: 'iTrace PH. Report. Trace. Connect.',
        container: true,
        excludeSemantics: true,
        child: DecoratedBox(
          // Figma gradient: from the top, slightly left, to the bottom right.
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-0.34, -0.94),
              end: Alignment(0.34, 0.94),
              colors: [
                AppColors.burgundy,
                AppColors.deepBurgundy,
                AppColors.splashDark,
              ],
              stops: [0, 0.55, 1],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // The glow behind the logo.
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0, -0.18),
                    radius: 0.55,
                    colors: [Color(0x99D6504C), Color(0x00C03C3A)],
                  ),
                ),
              ),
              AnimatedBuilder(
                animation: trace,
                builder: (context, _) => CustomPaint(
                  painter: SplashNetworkPainter(progress: trace.value),
                ),
              ),
              SafeArea(
                child: Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _Mark(
                                  scale: logo,
                                  fade: logoFade,
                                  rings: rings,
                                ),
                                const SizedBox(height: AppSpacing.xl),
                                _FadeUp(
                                  animation: name,
                                  child: Text.rich(
                                    const TextSpan(
                                      text: 'iTrace ',
                                      children: [
                                        TextSpan(
                                          text: 'PH',
                                          style: TextStyle(
                                            color: AppColors.paleBlush,
                                          ),
                                        ),
                                      ],
                                    ),
                                    textScaler: TextScaler.noScaling,
                                    style: AppType.splashWordmark.copyWith(
                                      color: AppColors.pureWhite,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                _FadeUp(
                                  animation: tagline,
                                  child: Text(
                                    'Report. Trace. Connect.',
                                    textScaler: TextScaler.noScaling,
                                    style: AppType.splashTagline.copyWith(
                                      color: const Color(0xD1FFFFFF),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                      child: FadeTransition(
                        opacity: tagline,
                        child: Text(
                          'Para sa mas ligtas na komunidad.',
                          textAlign: TextAlign.center,
                          textScaler: TextScaler.noScaling,
                          style: AppType.splashFooter.copyWith(
                            color: const Color(0x99FFFFFF),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The white "iT" circle with its two rings.
class _Mark extends StatelessWidget {
  const _Mark({required this.scale, required this.fade, required this.rings});

  final Animation<double> scale;
  final Animation<double> fade;
  final Animation<double> rings;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 204,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ScaleTransition(
            scale: Tween<double>(begin: 0.7, end: 1).animate(rings),
            child: FadeTransition(
              opacity: rings,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  _ring(204, const Color(0x1FFFFFFF)),
                  _ring(156, const Color(0x42FFFFFF)),
                ],
              ),
            ),
          ),
          FadeTransition(
            opacity: fade,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.6, end: 1).animate(scale),
              child: Container(
                width: 112,
                height: 112,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.pureWhite,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x38000000),
                      blurRadius: 27,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                child: Text(
                  'iT',
                  textScaler: TextScaler.noScaling,
                  style: AppType.splashMark.copyWith(color: AppColors.burgundy),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _ring(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color),
      ),
    );
  }
}

/// Fades [child] in while it rises a few pixels.
class _FadeUp extends StatelessWidget {
  const _FadeUp({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.3),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }
}
