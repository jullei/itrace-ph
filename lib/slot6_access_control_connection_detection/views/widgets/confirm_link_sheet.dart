import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/personnel_sizes.dart';
import '../../../shared/constants/personnel_text_styles.dart';
import '../../../shared/widgets/demo_note.dart';
import '../../../slot5_incident_management/views/widgets/action_button.dart';
import '../../../slot5_incident_management/views/widgets/personnel_sheet.dart';
import '../../models/incident_case.dart';
import '../../services/slot6_live.dart';
import 'dismiss_reason_sheet.dart';
import 'whole_words_text.dart';

/// Figma 6.3 Confirm Link: adds this report to the match's existing case.
///
/// Figma says the officers will be notified. No one is, so the sheet says
/// "would be" and explains it. Figma's "if there were no existing case"
/// box is a designer note and is not shown.
class ConfirmLinkSheet extends StatefulWidget {
  const ConfirmLinkSheet({
    super.key,
    required this.thisReference,
    required this.matchReference,
    required this.incidentCase,
  });

  final String thisReference;
  final String matchReference;

  /// The match's existing case, or null when the link starts a new case.
  final IncidentCase? incidentCase;

  /// Completes with true only if the officer confirmed.
  static Future<bool> show(
    BuildContext context, {
    required String thisReference,
    required String matchReference,
    required IncidentCase? incidentCase,
  }) async {
    final bool? isConfirmed = await PersonnelSheet.show<bool>(
      context,
      ConfirmLinkSheet(
        thisReference: thisReference,
        matchReference: matchReference,
        incidentCase: incidentCase,
      ),
    );
    return isConfirmed ?? false;
  }

  @override
  State<ConfirmLinkSheet> createState() => _ConfirmLinkSheetState();
}

class _ConfirmLinkSheetState extends State<ConfirmLinkSheet> {
  bool _isClosing = false;

  void _close(bool isConfirmed) {
    if (_isClosing) return;
    _isClosing = true;
    Navigator.of(context).pop(isConfirmed);
  }

  @override
  Widget build(BuildContext context) {
    final TextStyle meta = PersonnelTextStyles.meta.copyWith(
      color: AppColors.textMuted,
    );

    return PersonnelSheet(
      children: [
        WholeWordsText(
          'Link these reports?',
          style: DismissReasonSheet.titleStyle.copyWith(
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: PersonnelSizes.space4),
        // References cannot wrap, so with very large text the line
        // shrinks just enough to keep them whole.
        WholeWordsText(
          '${widget.thisReference} matches ${widget.matchReference}.',
          style: meta,
        ),
        const SizedBox(height: PersonnelSizes.space12),
        _ExistingCaseBox(
          matchReference: widget.matchReference,
          caseNumber: widget.incidentCase?.caseNumber,
        ),
        const SizedBox(height: PersonnelSizes.space12),
        if (widget.incidentCase != null) Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Image.asset(
                'assets/icons/bell_small.png',
                width: 12,
                height: 12,
                color: AppColors.burgundy,
                excludeFromSemantics: true,
              ),
            ),
            const SizedBox(width: PersonnelSizes.space8),
            Expanded(
              child: Text(
                '${widget.incidentCase!.officersInWords} would be notified.',
                style: PersonnelTextStyles.pill.copyWith(
                  color: AppColors.textDark,
                ),
              ),
            ),
          ],
        ),
        if (widget.incidentCase != null)
          const SizedBox(height: PersonnelSizes.space12),
        if (!slot6IsLive) ...[
          const DemoNote(
            message: 'Demo only. No one is notified and nothing is saved.',
          ),
          const SizedBox(height: PersonnelSizes.space12),
        ],
        ActionButton(
          label: 'Confirm and update case',
          kind: ActionKind.primary,
          onTap: () => _close(true),
        ),
        const SizedBox(height: PersonnelSizes.space8),
        ActionButton(
          label: 'Cancel',
          kind: ActionKind.quiet,
          onTap: () => _close(false),
        ),
      ],
    );
  }
}

/// Pale Blush box with a Burgundy border, as in Figma 6.3.
class _ExistingCaseBox extends StatelessWidget {
  const _ExistingCaseBox({
    required this.matchReference,
    required this.caseNumber,
  });

  final String matchReference;
  final String? caseNumber;

  @override
  Widget build(BuildContext context) {
    final TextStyle meta = PersonnelTextStyles.meta.copyWith(
      color: AppColors.textMuted,
    );

    return Container(
      padding: const EdgeInsets.all(PersonnelSizes.cardPadding),
      decoration: BoxDecoration(
        color: AppColors.paleBlush,
        borderRadius: BorderRadius.circular(PersonnelSizes.cardRadius),
        border: Border.all(color: AppColors.burgundy, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Image.asset(
              'assets/icons/function_records.png',
              width: 18,
              height: 18,
              excludeFromSemantics: true,
            ),
          ),
          const SizedBox(width: PersonnelSizes.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  caseNumber == null ? 'New case' : 'Existing case found',
                  style: PersonnelTextStyles.action.copyWith(
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: PersonnelSizes.space4),
                if (caseNumber == null)
                  Text(
                    'A new case will be started from these two reports.',
                    style: meta,
                  )
                else ...[
                  WholeWordsText(
                    '$matchReference is already in $caseNumber.',
                    style: meta,
                  ),
                  Text('This report will be added to that case.', style: meta),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
