import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../services/slot6_live.dart';
import 'whole_words_text.dart';

/// Figma 6.6's green banner after a link.
///
/// Figma says the officers were notified. No one was, so it says so.
class CaseUpdatedBanner extends StatelessWidget {
  const CaseUpdatedBanner({super.key, required this.title});

  /// For example "Case updated · ITP-2026-0131 linked".
  final String title;

  static String get message =>
      slot6IsLive ? 'Link saved.' : 'Demo only. No one was notified.';

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(PersonnelSizes.cardPadding),
        decoration: BoxDecoration(
          color: AppColors.successTint,
          borderRadius: BorderRadius.circular(PersonnelSizes.cardRadius),
          border: Border.all(color: AppColors.softGrey),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Figma: a green circle with a white tick.
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.successGreen,
                shape: BoxShape.circle,
              ),
              child: Image.asset(
                'assets/icons/check_white.png',
                width: 12,
                height: 12,
                excludeFromSemantics: true,
              ),
            ),
            const SizedBox(width: PersonnelSizes.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // References cannot wrap, so with very large text the
                  // title shrinks just enough to keep them whole.
                  WholeWordsText(
                    title,
                    style: PersonnelTextStyles.pill.copyWith(
                      color: AppColors.successGreen,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: PersonnelSizes.space2),
                  Text(
                    message,
                    style: PersonnelTextStyles.meta.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
