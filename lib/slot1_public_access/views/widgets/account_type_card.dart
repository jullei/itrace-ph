import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../models/account_type.dart';

/// Selectable card for one account type.
class AccountTypeCard extends StatelessWidget {
  const AccountTypeCard({
    super.key,
    required this.type,
    required this.isSelected,
    required this.onTap,
  });

  final AccountType type;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String? note = type.note;
    final double borderWidth = isSelected ? 1.582 : 1.055;

    // Figma uses a larger gap on the card that has a pill.
    final SizedBox textGap = SizedBox(height: note == null ? 2.11 : 4.22);

    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isSelected,
      child: Material(
        color: isSelected ? AppColors.paleBlush : AppColors.pureWhite,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.88),
          side: BorderSide(
            color: isSelected ? AppColors.burgundy : AppColors.softGrey,
            width: borderWidth,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(14.77 + borderWidth),
            child: Row(
              children: [
                _IconTile(iconPath: type.iconPath, color: _accentColor),
                const SizedBox(width: 12.66),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        type.title,
                        style: AppTextStyles.cardTitle.copyWith(
                          color: AppColors.textDark,
                        ),
                      ),
                      textGap,
                      Text(
                        type.description,
                        style: AppTextStyles.small.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                      if (note != null) ...[
                        textGap,
                        _NotePill(text: note, color: _accentColor),
                      ],
                    ],
                  ),
                ),
                if (isSelected) ...[
                  const SizedBox(width: 12.66),
                  Image.asset(
                    'assets/icons/account_check.png',
                    width: 18.99,
                    height: 18.99,
                    excludeFromSemantics: true,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Color of the icon tile and pill. It is darker on a selected card, so
  /// they stay visible on the Pale Blush background.
  Color get _accentColor =>
      isSelected ? AppColors.blushPink : AppColors.paleBlush;
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.iconPath, required this.color});

  final String iconPath;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42.2,
      height: 42.2,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(11.605),
      ),
      child: Image.asset(
        iconPath,
        width: 23.21,
        height: 23.21,
        excludeFromSemantics: true,
      ),
    );
  }
}

class _NotePill extends StatelessWidget {
  const _NotePill({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    // Shrinks the pill only if the card is too narrow for it.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9.495, vertical: 4.22),
        decoration: ShapeDecoration(color: color, shape: const StadiumBorder()),
        child: Text(
          text,
          maxLines: 1,
          softWrap: false,
          style: AppTextStyles.tag.copyWith(color: AppColors.deepBurgundy),
        ),
      ),
    );
  }
}
