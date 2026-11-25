import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/widgets/page_top_bar.dart';
import '../controllers/safety_tips_controller.dart';
import 'widgets/public_bottom_nav.dart';
import 'widgets/safety_tip_row.dart';
import 'widgets/warning_banner.dart';

/// Figma 1.4 Explore · Safety Tips.
class SafetyTipsView extends StatefulWidget {
  const SafetyTipsView({super.key});

  @override
  State<SafetyTipsView> createState() => _SafetyTipsViewState();
}

class _SafetyTipsViewState extends State<SafetyTipsView> {
  static const SizedBox _gap = SizedBox(height: 12.66);

  late final SafetyTipsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = SafetyTipsController(Navigator.of(context));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: PublicBottomNav(
        selectedTab: PublicNavTab.explore,
        onHome: _controller.goHome,
        onGuide: _controller.openGuide,
        onLogIn: _controller.logIn,
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.screenPadding,
            8.44,
            AppConstants.screenPadding,
            16.88,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageTopBar(title: 'Safety Tips', onBack: _controller.goBack),
              _gap,
              Text(
                'Simple habits that keep you and your money safe online.',
                style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
              ),
              for (final tip in _controller.tips) ...[
                _gap,
                SafetyTipRow(tip: tip),
              ],
              _gap,
              const WarningBanner(
                message: 'Think you were scammed? Stop replying and report it.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
