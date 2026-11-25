import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';

/// Back arrow with a centered page title.
class PageTopBar extends StatelessWidget {
  const PageTopBar({super.key, required this.title, required this.onBack});

  static const double _iconSize = 33.76;

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6.33, bottom: 10.55),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Back',
            child: InkResponse(
              onTap: onBack,
              radius: _iconSize / 2,
              child: Image.asset(
                'assets/icons/arrow_left.png',
                width: _iconSize,
                height: _iconSize,
                excludeFromSemantics: true,
              ),
            ),
          ),
          const SizedBox(width: 8.44),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.pageTitle.copyWith(
                color: AppColors.textDark,
              ),
            ),
          ),
          // Balances the arrow so the title stays centered.
          const SizedBox(width: 8.44 + _iconSize),
        ],
      ),
    );
  }
}
