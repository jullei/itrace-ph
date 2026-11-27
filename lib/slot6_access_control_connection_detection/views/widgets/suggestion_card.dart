import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../../slot5_incident_management/views/widgets/shadow_card.dart';
import '../../../slot5_incident_management/views/widgets/small_button.dart';
import '../../models/match_confidence.dart';
import '../../models/related_suggestion.dart';
import 'confidence_pill.dart';

/// One suggested related report in Figma 6.1.
///
/// Only the Compare button can be tapped, as in Figma.
class SuggestionCard extends StatelessWidget {
  const SuggestionCard({
    super.key,
    required this.suggestion,
    required this.onCompare,
  });

  final RelatedSuggestion suggestion;
  final VoidCallback onCompare;

  @override
  Widget build(BuildContext context) {
    // Figma fills Compare only for High confidence, also in 6.5 where a
    // Medium suggestion is first.
    final Widget compare = suggestion.confidence == MatchConfidence.high
        ? SmallButton(label: 'Compare', onTap: onCompare)
        : SmallButton.outlined(label: 'Compare', onTap: onCompare);

    // One group, so "Compare" is heard with its report. Its parts keep their
    // own nodes, so Compare stays a separate button.
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: ShadowCard(
        padding: PersonnelSizes.cardPadding,
        radius: PersonnelSizes.cardRadius,
        border: const BorderSide(color: AppColors.softGrey),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Wrap moves the pill to a new line if it does not fit.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: PersonnelSizes.space8,
              runSpacing: PersonnelSizes.space4,
              children: [
                // A reference cannot wrap at its hyphens, so with very large
                // text it shrinks to fit instead of breaking inside a number.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    suggestion.reference,
                    style: PersonnelTextStyles.cardTitle.copyWith(
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                ConfidencePill(confidence: suggestion.confidence),
              ],
            ),
            const SizedBox(height: PersonnelSizes.space4),
            Text(
              // Non-breaking spaces keep the date on one line.
              '${suggestion.title} · '
              '${suggestion.dateLabel.replaceAll(' ', ' ')}',
              style: PersonnelTextStyles.meta.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: PersonnelSizes.space6),
            // Wrap moves the button to a new line if it does not fit.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: PersonnelSizes.space8,
              runSpacing: PersonnelSizes.space4,
              children: [
                Text(
                  suggestion.matchReasons.join(' · '),
                  style: PersonnelTextStyles.pill.copyWith(
                    color: AppColors.warningText,
                  ),
                ),
                compare,
              ],
            ),
          ],
        ),
      ),
    );
  }
}
