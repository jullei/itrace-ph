import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../models/incident_report.dart';
import 'action_button.dart';
import 'personnel_sheet.dart';

/// Figma "Modal · Success confirmation".
///
/// In the demonstration the text says nothing is verified, saved or sent.
/// With the backend ([isLive]) it appears only after the first screening was
/// saved, and says only that. It does not say the report is Verified: the
/// Admin's second screening comes first.
class VerifySuccessSheet extends StatelessWidget {
  const VerifySuccessSheet({
    super.key,
    required this.report,
    this.isLive = false,
  });

  final IncidentReport report;

  /// True after the first screening was really saved. Shown only then.
  final bool isLive;

  /// Returns true only if the officer chose to proceed.
  static Future<bool> show(
    BuildContext context,
    IncidentReport report, {
    bool isLive = false,
  }) async {
    final bool? isProceeding = await PersonnelSheet.show<bool>(
      context,
      VerifySuccessSheet(report: report, isLive: isLive),
    );
    return isProceeding ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PersonnelSheet(
      children: [
        const SizedBox(height: 4),
        const Center(child: _SuccessBadge()),
        const SizedBox(height: 10),
        Text(
          isLive
              ? 'First screening saved'
              : 'Verification demonstration complete',
          textAlign: TextAlign.center,
          style: AppTextStyles.detailTitle.copyWith(color: AppColors.textDark),
        ),
        const SizedBox(height: 4),
        Text(
          isLive
              ? 'All 5 checks were recorded. ${report.reference} stays Under '
                    'Review until the Admin completes the second screening.'
              : 'The verification workflow has been demonstrated. The report '
                    'status remains Submitted.',
          textAlign: TextAlign.center,
          style: AppTextStyles.meta.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 10),
        if (!isLive) ...[
          const _DemoNote(),
          const SizedBox(height: 10),
          _NotificationBox(report: report),
          const SizedBox(height: 8),
        ],
        ActionButton(
          label: isLive ? 'Back to reports' : 'Proceed to Incident Management',
          kind: ActionKind.primary,
          onTap: () => Navigator.of(context).pop(true),
        ),
      ],
    );
  }
}

class _SuccessBadge extends StatelessWidget {
  const _SuccessBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 56,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.cream,
        shape: BoxShape.circle,
      ),
      child: Image.asset(
        'assets/icons/check_success.png',
        width: 26,
        height: 26,
        excludeFromSemantics: true,
      ),
    );
  }
}

/// Tells the user that nothing really happened. Not part of the Figma design.
class _DemoNote extends StatelessWidget {
  const _DemoNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.cream,
        border: Border.all(color: AppColors.warningText),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        'Demo only. No findings were saved, the report status was not changed, '
        'and no notification was sent.',
        textAlign: TextAlign.center,
        style: AppTextStyles.meta.copyWith(
          color: AppColors.warningText,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Example of the message the reporter would get. It is not sent, and says so.
class _NotificationBox extends StatelessWidget {
  const _NotificationBox({required this.report});

  final IncidentReport report;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.mistWhite,
        border: Border.all(color: AppColors.softGrey),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset(
                'assets/icons/bell_small.png',
                width: 12,
                height: 12,
                excludeFromSemantics: true,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Example for ${report.reporterName} · Not sent',
                  style: AppTextStyles.meta.copyWith(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Your report ${report.reference} has been verified and is now an '
            'incident.',
            style: AppTextStyles.fileName.copyWith(
              color: AppColors.textDark,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
