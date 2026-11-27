import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_text_styles.dart';

/// Grey label, for example "Original" in Figma 6.6. Same shape as
/// StatusPill.
class TagPill extends StatelessWidget {
  const TagPill({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9.5, vertical: 4.2),
      decoration: const ShapeDecoration(
        color: AppColors.softGrey,
        shape: StadiumBorder(),
      ),
      child: Text(
        label,
        style: PersonnelTextStyles.pill.copyWith(color: AppColors.textMuted),
      ),
    );
  }
}
