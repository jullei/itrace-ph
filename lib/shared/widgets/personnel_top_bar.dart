import 'dart:math';

import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';
import 'whole_words_text.dart';

/// Back arrow with a centered title, for personnel detail screens.
///
/// With [onHome], a Home icon fills the empty slot on the right. It takes no
/// extra room, so the title stays where it was.
class PersonnelTopBar extends StatelessWidget {
  const PersonnelTopBar({
    super.key,
    required this.title,
    required this.onBack,
    this.backLabel = 'Back',
    this.onHome,
    this.padding = const EdgeInsets.only(top: 6, bottom: 12),
  });

  static const double _iconSize = 32;

  /// Tap area of the Home icon. Larger than the icon itself.
  static const double _homeTapSize = 44;

  final String title;
  final VoidCallback onBack;

  /// What screen readers call the arrow, for example "Back to Home" when
  /// it returns to the dashboard instead of the previous page.
  final String backLabel;

  /// Returns to the Personnel Dashboard. No Home icon when null.
  final VoidCallback? onHome;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? onHome = this.onHome;
    final Widget bar = Padding(
      padding: padding,
      child: Row(
        children: [
          Semantics(
            button: true,
            label: backLabel,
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
            // With very large text a long word, such as a reference or
            // "Evidence", shrinks just enough to stay whole.
            child: WholeWordsText(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.detailTitle.copyWith(
                color: AppColors.textDark,
              ),
            ),
          ),
          // Balances the arrow so the title stays centered. The Home icon is
          // drawn over this space.
          const SizedBox(width: 8 + _iconSize),
        ],
      ),
    );
    if (onHome == null) return bar;

    // How far the tap area reaches above and below the 32 px icon row, so
    // it is 44 tall without making the bar taller.
    const double reach = (_homeTapSize - _iconSize) / 2;

    return Stack(
      children: [
        bar,
        Positioned(
          right: 0,
          width: _homeTapSize,
          top: max(0, padding.top - reach),
          bottom: max(0, padding.bottom - reach),
          child: Semantics(
            button: true,
            label: 'Back to dashboard',
            child: InkResponse(
              onTap: onHome,
              radius: _homeTapSize / 2,
              child: Align(
                alignment: Alignment.centerRight,
                // Same 32 px box and color as the back arrow.
                child: SizedBox.square(
                  dimension: _iconSize,
                  child: Center(
                    child: Image.asset(
                      'assets/icons/nav_home.png',
                      width: 24,
                      height: 24,
                      color: AppColors.textDark,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
