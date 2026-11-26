import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/constants/app_constants.dart';
import '../controllers/splash_controller.dart';
import 'widgets/itrace_logo.dart';

/// Figma 1.0 Splash.
class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> {
  late final SplashController _controller;

  @override
  void initState() {
    super.initState();
    _controller = SplashController(Navigator.of(context))..start();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          // Scrolls only if the content does not fit.
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.screenPadding,
              8.44,
              AppConstants.screenPadding,
              16.88,
            ),
            child: Column(
              children: [
                const ITraceLogo(size: 101.28, fontSize: 26.375),
                const SizedBox(height: 10.55),
                // Shrinks only if very large text would not fit. Never breaks.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    AppConstants.brandName,
                    style: AppTextStyles.display.copyWith(
                      color: AppColors.burgundy,
                    ),
                  ),
                ),
                const SizedBox(height: 10.55),
                Text(
                  'Report scams. Trace incidents.\nStay safe online.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 10.55),
                Text(
                  AppConstants.versionLabel,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
