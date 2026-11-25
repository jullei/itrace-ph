import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../models/account_type.dart';

/// Switch between the two login pages.
class LoginSegments extends StatelessWidget {
  const LoginSegments({
    super.key,
    required this.selected,
    required this.onSwitch,
  });

  final AccountType selected;

  /// Called when the other segment is tapped.
  final VoidCallback onSwitch;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4.22),
      decoration: BoxDecoration(
        color: AppColors.softGrey,
        borderRadius: BorderRadius.circular(12.66),
      ),
      child: Row(
        spacing: 4.22,
        children: [
          for (final type in AccountType.values)
            Expanded(
              child: _Segment(
                label: type.title,
                isSelected: type == selected,
                onTap: type == selected ? null : onSwitch,
              ),
            ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.label, required this.isSelected, this.onTap});

  final String label;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: isSelected ? AppColors.pureWhite : Colors.transparent,
        borderRadius: BorderRadius.circular(9.495),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: 35.87,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Center(
              // Shrinks the label only if it does not fit.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: AppTextStyles.label.copyWith(
                    color: isSelected
                        ? AppColors.burgundy
                        : AppColors.textMuted,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
