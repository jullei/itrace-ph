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
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: PersonnelTextStyles.sectionHeading.copyWith(
                color: AppColors.textDark,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Text link beside a section title, for example "See all".
class SectionLink extends StatelessWidget {
  const SectionLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Text(
          label,
          style: AppTextStyles.actionLink.copyWith(color: AppColors.burgundy),
        ),
      ),
    );
  }
}
