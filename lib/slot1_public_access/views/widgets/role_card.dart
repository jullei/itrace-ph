import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../models/about_content.dart';

/// Card describing one type of user.
class RoleCard extends StatelessWidget {
  const RoleCard({super.key, required this.role});

  final AboutRole role;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12.66),
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        border: Border.all(color: AppColors.softGrey, width: 1.055),
        borderRadius: BorderRadius.circular(16.88),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Shrinks the pill only if the card is too narrow for it.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 9.5,
                vertical: 4.2,
              ),
              decoration: const ShapeDecoration(
                color: AppColors.paleBlush,
                shape: StadiumBorder(),
              ),
              child: Text(
                role.name,
                // One line, so the card is not sized for wrapped text.
                maxLines: 1,
                softWrap: false,
                style: AppTextStyles.tag.copyWith(
                  color: AppColors.deepBurgundy,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4.22),
          Text(
            role.description,
            style: AppTextStyles.caption.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
