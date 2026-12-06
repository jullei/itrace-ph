import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import 'shadow_card.dart';

/// Tappable row for one administrative function.
class FunctionRow extends StatelessWidget {
  const FunctionRow({
    super.key,
    required this.title,
    required this.description,
    required this.iconPath,
    required this.onTap,
  });

  final String title;
  final String description;
  final String iconPath;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: ShadowCard(
        padding: 10,
        radius: 14,
        border: const BorderSide(color: AppColors.softGrey),
        onTap: onTap,
        child: ConstrainedBox(
          // Figma: the row is 57 tall.
          constraints: const BoxConstraints(minHeight: 57 - 2 * 10 - 2),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.paleBlush,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Image.asset(
                  iconPath,
                  width: 18,
                  height: 18,
                  excludeFromSemantics: true,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.itemTitle.copyWith(
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      description,
                      style: AppTextStyles.meta.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Image.asset(
                'assets/icons/chevron_right.png',
                width: 16,
                height: 16,
                excludeFromSemantics: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
