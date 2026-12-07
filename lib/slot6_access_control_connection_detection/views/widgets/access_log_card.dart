import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../../slot5_incident_management/views/widgets/shadow_card.dart';
import '../../models/access_log_entry.dart';
import '../../services/slot6_live.dart';
import 'card_label.dart';
import 'whole_words_text.dart';

/// Figma 6.10's access log. These entries are samples: nothing is logged.
class AccessLogCard extends StatelessWidget {
  const AccessLogCard({
    super.key,
    required this.entries,
    required this.timeLabel,
  });

  final List<AccessLogEntry> entries;
  final String Function(AccessLogEntry entry) timeLabel;

  @override
  Widget build(BuildContext context) {
    return ShadowCard(
      padding: PersonnelSizes.cardPadding,
      radius: PersonnelSizes.cardRadius,
      border: const BorderSide(color: AppColors.softGrey),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // "Sample entries" is Figma's note for its sample data.
          const CardLabel(
            slot6IsLive ? 'Access log' : 'Access log · Sample entries',
          ),
          const SizedBox(height: PersonnelSizes.space4),
          if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(
                vertical: PersonnelSizes.space6,
              ),
              child: Text(
                'No access recorded yet.',
                style: PersonnelTextStyles.meta.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ),
          for (final entry in entries)
            _Entry(entry: entry, time: timeLabel(entry)),
        ],
      ),
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({required this.entry, required this.time});

  final AccessLogEntry entry;
  final String time;

  @override
  Widget build(BuildContext context) {
    // Figma: a refused attempt in Burgundy. It is also written out, so
    // color is not the only sign.
    final String spoken = entry.isDenied
        ? '${entry.actor}, blocked, not authorized. $time.'
        : '${entry.description}. $time.';

    return Semantics(
      container: true,
      label: spoken,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: PersonnelSizes.space6),
        // The time moves under the text when there is no room beside it.
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: PersonnelSizes.space12,
          runSpacing: PersonnelSizes.space2,
          children: [
            // A file name is one long word: with very large text the line
            // shrinks just enough to keep it whole.
            WholeWordsText(
              entry.description,
              style: PersonnelTextStyles.pill.copyWith(
                color: entry.isDenied ? AppColors.burgundy : AppColors.textDark,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              time,
              style: PersonnelTextStyles.meta.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
