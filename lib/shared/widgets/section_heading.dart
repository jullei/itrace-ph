import 'dart:math';

import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';
import '../constants/personnel_sizes.dart';
import '../constants/personnel_text_styles.dart';

/// Section title for personnel screens.
///
/// [trailing] goes on the right, for example a [SectionLink] or an InfoPill.
class SectionHeading extends StatelessWidget {
  const SectionHeading({
    super.key,
    required this.title,
    this.trailing,
    this.padding = const EdgeInsets.only(
      top: PersonnelSizes.sectionTop,
      bottom: PersonnelSizes.sectionBottom,
    ),
  });

  final String title;
  final Widget? trailing;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final TextStyle titleStyle = PersonnelTextStyles.sectionHeading.copyWith(
      color: AppColors.textDark,
    );
    EdgeInsets space = padding;

    // A link's tap area is taller than the title. Take the difference out of
    // the padding, so the title and link text stay where they were.
    if (trailing is SectionLink) {
      final TextPainter painter = TextPainter(
        text: TextSpan(text: title, style: titleStyle),
        textScaler: MediaQuery.textScalerOf(context),
        textDirection: TextDirection.ltr,
      )..layout();
      final double extra = (SectionLink.tapHeight - painter.height) / 2;
      painter.dispose();
      if (extra > 0) {
        space = EdgeInsets.only(
          top: max(0, padding.top - extra),
          bottom: max(0, padding.bottom - extra),
        );
      }
    }

    return Padding(
      padding: space,
      child: Row(
        children: [
          Expanded(child: Text(title, style: titleStyle)),
          ?trailing,
        ],
      ),
    );
  }
}

/// Text link beside a section title, for example "See all".
class SectionLink extends StatelessWidget {
  const SectionLink({super.key, required this.label, required this.onTap});

  /// Smallest height of the tap area.
  static const double tapHeight = 44;

  /// Extra tap area to the left of the text. The text stays at the margin.
  static const double _tapWidth = 8;

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: tapHeight),
          child: Padding(
            padding: const EdgeInsets.only(left: _tapWidth),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: AppTextStyles.actionLink.copyWith(
                  color: AppColors.burgundy,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
