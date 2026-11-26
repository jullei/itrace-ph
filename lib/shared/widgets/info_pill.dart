import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/personnel_text_styles.dart';

/// Small pink label, for example "Internal". Not for statuses: those use
/// StatusPill.
class InfoPill extends StatelessWidget {
  const InfoPill({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9.5, vertical: 4.2),
      decoration: const ShapeDecoration(
        color: AppColors.paleBlush,
        shape: StadiumBorder(),
      ),
      child: Text(
        label,
        style: PersonnelTextStyles.pill.copyWith(color: AppColors.deepBurgundy),
      ),
    );
  }
}
