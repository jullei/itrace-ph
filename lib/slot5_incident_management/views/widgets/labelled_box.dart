import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';

/// Read-only field: a label above a box.
///
/// [isSelect] adds Figma's down arrow. It opens nothing, because Figma does
/// not show the choices.
class LabelledBox extends StatelessWidget {
  const LabelledBox({
    super.key,
    required this.label,
    required this.value,
    this.isSelect = false,
  });

  final String label;
  final String value;
  final bool isSelect;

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
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: AppColors.pureWhite,
              border: Border.all(color: AppColors.softGrey, width: 1.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value,
                    style: AppTextStyles.searchInput.copyWith(
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                if (isSelect) ...[
                  const SizedBox(width: 8),
                  Image.asset(
                    'assets/icons/chevron_down.png',
                    width: 16,
                    height: 16,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
