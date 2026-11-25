import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import 'shadow_card.dart';

/// One check in the verification checklist. The whole row is tappable.
class ChecklistRow extends StatelessWidget {
  const ChecklistRow({
    super.key,
    required this.label,
    required this.isChecked,
    required this.onTap,
  });

  final String label;
  final bool isChecked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: isChecked,
      child: ShadowCard(
        padding: 12,
        color: isChecked ? AppColors.blushPink : AppColors.pureWhite,
        onTap: onTap,
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isChecked ? AppColors.burgundy : null,
                border: Border.all(
                  color: isChecked ? AppColors.burgundy : AppColors.warmGrey,
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(7),
              ),
              child: isChecked
                  ? Image.asset(
                      'assets/icons/check_white.png',
                      width: 13,
                      height: 13,
                      excludeFromSemantics: true,
                    )
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.fileName.copyWith(
                  color: AppColors.textDark,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
