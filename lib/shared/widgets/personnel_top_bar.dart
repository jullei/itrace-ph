import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';

/// Back arrow with a centered title, for personnel detail screens.
class PersonnelTopBar extends StatelessWidget {
  const PersonnelTopBar({
    super.key,
    required this.title,
    required this.onBack,
    this.padding = const EdgeInsets.only(top: 6, bottom: 12),
  });

  static const double _iconSize = 32;

  final String title;
  final VoidCallback onBack;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Back',
            child: InkResponse(
              onTap: onBack,
              radius: _iconSize / 2,
              child: Image.asset(
                'assets/icons/arrow_left_32.png',
                width: _iconSize,
                height: _iconSize,
                excludeFromSemantics: true,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.detailTitle.copyWith(
                color: AppColors.textDark,
              ),
            ),
          ),
          // Balances the arrow so the title stays centered.
          const SizedBox(width: 8 + _iconSize),
        ],
      ),
    );
  }
}
