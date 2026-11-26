import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/constants/personnel_sizes.dart';

/// Read-only field: a label above a grey box.
///
/// The grey fill and missing border show that it cannot be changed.
class LabelledBox extends StatelessWidget {
  const LabelledBox({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$label, read-only',
      value: value,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            style: AppTextStyles.actionLink.copyWith(color: AppColors.textDark),
          ),
          const SizedBox(height: 4),
          Container(
            // Same height as the old box with its 1.5 border.
            padding: const EdgeInsets.all(12.5),
            decoration: BoxDecoration(
              color: AppColors.softGrey,
              borderRadius: BorderRadius.circular(PersonnelSizes.controlRadius),
            ),
            child: Text(
              value,
              style: AppTextStyles.searchInput.copyWith(
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
