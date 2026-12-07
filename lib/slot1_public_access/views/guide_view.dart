import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_type.dart';
import '../controllers/guide_controller.dart';
import '../models/guide_step.dart';
import 'widgets/auth_page.dart';
import 'widgets/form_parts.dart';
import 'widgets/public_bottom_nav.dart';
import 'widgets/segmented_tabs.dart';

/// Figma 1.7 Guide: Get started and File a report, as two tabs. The steps
/// slide between tabs and the buttons stay at the bottom of the screen.
class GuideView extends StatefulWidget {
  const GuideView({super.key});

  @override
  State<GuideView> createState() => _GuideViewState();
}

class _GuideViewState extends State<GuideView> {
  late final GuideController _controller;

  @override
  void initState() {
    super.initState();
    _controller = GuideController(Navigator.of(context));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final GuideTab tab = _controller.tab;
        return AuthPage(
          gap: AppSpacing.md,
          maxContentWidth: AppSpacing.maxWideContentWidth,
          bottomNavigationBar: PublicBottomNav(
            selectedTab: PublicNavTab.guide,
            onHome: _controller.goHome,
            onExplore: _controller.openExplore,
            onLogIn: _controller.logIn,
          ),
          sideNavigation: PublicRail(
            selectedTab: PublicNavTab.guide,
            onHome: _controller.goHome,
            onExplore: _controller.openExplore,
            onLogIn: _controller.logIn,
          ),
          footer: [
            TabPageSwitcher(
              child: Column(
                key: ValueKey<GuideTab>(tab),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.sm,
                children: switch (tab) {
                  // Figma 1.7.1.
                  GuideTab.getStarted => [
                    FormButton(
                      label: 'Create an account',
                      onPressed: _controller.createAccount,
                    ),
                    FormButton.outlined(
                      label: 'Log in',
                      onPressed: _controller.logIn,
                    ),
                  ],
                  // Figma 1.7.2: the report form comes after logging in.
                  GuideTab.fileReport => [
                    FormButton(
                      label: 'Start a report',
                      onPressed: _controller.startReport,
                    ),
                  ],
                },
              ),
            ),
          ],
          children: [
            const AuthHeading('Guide'),
            SegmentedTabs<GuideTab>(
              values: GuideTab.values,
              labelOf: (tab) => tab.label,
              selected: tab,
              onSelected: _controller.selectTab,
            ),
            TabPageSwitcher(
              child: Column(
                key: ValueKey<GuideTab>(tab),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.sm,
                children: [
                  AuthSubtitle(
                    tab == GuideTab.getStarted
                        ? 'New to iTracePH? Follow these steps before you '
                              'register or log in.'
                        : 'Prepare before you report. This guide does not '
                              'file a report with any agency.',
                  ),
                  _responsiveSteps(),
                  if (tab == GuideTab.getStarted) const _PrivacyNotice(),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _responsiveSteps() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isNarrow =
            constraints.maxWidth < Slot1Breakpoints.twoColumns;
        final double cardWidth = isNarrow
            ? constraints.maxWidth
            : (constraints.maxWidth - AppSpacing.sm) / 2;
        final double cardHeight = _equalCardHeight(
          context,
          _controller.steps,
          cardWidth,
        );
        final List<Widget> steps = [
          for (final (index, step) in _controller.steps.indexed)
            SizedBox(
              width: cardWidth,
              // At least the tallest step, so the cards match; never less
              // than a card's own text, so large text cannot overflow.
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: cardHeight),
                child: GuideStepCard(
                  number: index + 1,
                  title: step.title,
                  description: step.description,
                ),
              ),
            ),
        ];

        if (isNarrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: steps,
          );
        }
        return Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: steps,
        );
      },
    );
  }

  double _equalCardHeight(
    BuildContext context,
    List<GuideStep> steps,
    double cardWidth,
  ) {
    // The card's padding and border on both sides, the number box and the
    // gap beside it.
    final double textWidth =
        cardWidth -
        2 * AppSpacing.md -
        2 * AppStroke.thin -
        36 -
        AppSpacing.sm;
    final TextScaler textScaler = MediaQuery.textScalerOf(context);
    final TextDirection textDirection = Directionality.of(context);
    double tallestText = 0;

    for (final step in steps) {
      final TextPainter title = TextPainter(
        text: TextSpan(
          text: step.title,
          style: AppType.bodyStrong.copyWith(color: AppColors.textDark),
        ),
        textDirection: textDirection,
        textScaler: textScaler,
      )..layout(maxWidth: textWidth);
      final TextPainter description = TextPainter(
        text: TextSpan(
          text: step.description,
          style: AppType.small.copyWith(color: AppColors.textMuted),
        ),
        textDirection: textDirection,
        textScaler: textScaler,
      )..layout(maxWidth: textWidth);
      final double textHeight =
          title.height + AppSpacing.xxs + description.height;
      if (textHeight > tallestText) tallestText = textHeight;
    }

    final double contentHeight = tallestText > 36 ? tallestText : 36;
    return contentHeight + 2 * AppSpacing.md + 2 * AppStroke.thin;
  }
}

/// Blue box with the Data Privacy notice (Figma "Banner · info").
class _PrivacyNotice extends StatelessWidget {
  const _PrivacyNotice();

  @override
  Widget build(BuildContext context) {
    final TextStyle text = AppType.small.copyWith(
      color: AppColors.statusInfoText,
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm + 2),
      decoration: BoxDecoration(
        color: AppColors.statusInfoBackground,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: [
          Row(
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 20,
                color: AppColors.statusInfoText,
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: Text(
                  dataPrivacyTitle,
                  style: text.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          Text(dataPrivacyText, style: text),
        ],
      ),
    );
  }
}
