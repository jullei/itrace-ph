import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/models/reporter_tab.dart';
import '../../shared/utils/reporter_tabs.dart';
import '../../shared/widgets/app_button.dart';
import '../controllers/report_flow_controller.dart';
import '../models/report_form_models.dart';
import 'widgets/flow_widgets.dart';

/// "We couldn’t submit your report": the report stays a draft.
class SubmitFailedStep extends StatelessWidget {
  const SubmitFailedStep({
    super.key,
    required this.controller,
    required this.onSaveDraft,
  });

  final ReportFlowController controller;
  final VoidCallback onSaveDraft;

  @override
  Widget build(BuildContext context) {
    final ReportFlowController c = controller;
    final int files = c.uploadedCount;
    return Column(
      children: [
        const SizedBox(height: AppSpacing.xxl),
        const CircleAvatar(
          radius: 40,
          backgroundColor: AppColors.paleBlush,
          child: Icon(Icons.wifi_off, size: 36, color: AppColors.burgundy),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          "We couldn’t submit your report",
          textAlign: TextAlign.center,
          style: AppTextStyles.heading.copyWith(color: AppColors.textDark),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Something went wrong while sending it. Your answers and files are safe. Check your connection and try again.',
          textAlign: TextAlign.center,
          style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.lg),
        Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: AppColors.pureWhite,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(color: AppColors.paleBlush),
          ),
          child: Row(
            children: [
              const Icon(Icons.description_outlined, color: AppColors.burgundy),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.categoryLabel,
                      style: AppTextStyles.bodyStrong.copyWith(
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      '${c.incidentAt == null ? '' : '${ReportDates.date(c.incidentAt!)} · '}$files ${files == 1 ? 'file' : 'files'} attached',
                      style: AppTextStyles.small.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const StatusChip(
                'Not sent',
                background: AppColors.softGrey,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        AppButton(label: 'Try again', isLoading: c.isBusy, onPressed: c.submit),
        const SizedBox(height: AppSpacing.xs),
        AppButton.outlined(label: 'Save as draft', onPressed: onSaveDraft),
      ],
    );
  }
}

/// "Report submitted" with the reference number from the database.
class ReportSubmittedView extends StatelessWidget {
  const ReportSubmittedView({super.key, required this.result});

  final SubmissionResult result;

  // Both keep the dashboard underneath, so Back from My Reports returns to
  // it (Final Paper 2.3.3.6) instead of leaving the app or, in a browser,
  // falling back to the Log In page.
  void _home(BuildContext context) =>
      ReporterTabs(Navigator.of(context)).open(ReporterTab.home);

  void _trackReport(BuildContext context) =>
      ReporterTabs(Navigator.of(context)).open(ReporterTab.myReports);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: ReportBottomNav(
        onSelect: (tab) => ReporterTabs(Navigator.of(context)).open(tab),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.maxContentWidth,
            ),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.page),
              children: [
                const SizedBox(height: AppSpacing.xxl),
                const Center(
                  child: CircleAvatar(
                    radius: 44,
                    backgroundColor: AppColors.paleBlush,
                    child: CircleAvatar(
                      radius: 28,
                      backgroundColor: AppColors.burgundy,
                      child: Icon(
                        Icons.check,
                        color: AppColors.pureWhite,
                        size: 30,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Report submitted',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.heading.copyWith(
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Thank you for speaking up. Authorized personnel will review your report and update you here.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.pureWhite,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: AppColors.paleBlush),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'REFERENCE NUMBER',
                        style: AppTextStyles.tag.copyWith(
                          color: AppColors.textMuted,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Semantics(
                        label: 'Reference number ${result.referenceNo}',
                        child: SelectableText(
                          result.referenceNo,
                          style: AppTextStyles.heading.copyWith(
                            color: AppColors.burgundy,
                          ),
                        ),
                      ),
                      const Divider(height: AppSpacing.xl),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Status',
                                style: AppTextStyles.small.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const StatusChip('Submitted'),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'Submitted',
                                style: AppTextStyles.small.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                ReportDates.dateTime(result.submittedAt),
                                style: AppTextStyles.bodyStrong.copyWith(
                                  color: AppColors.textDark,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  "Save this number. You’ll need it if you contact the authorities about this report.",
                  textAlign: TextAlign.center,
                  style: AppTextStyles.small.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  label: 'Track my report',
                  onPressed: () => _trackReport(context),
                ),
                const SizedBox(height: AppSpacing.xs),
                AppButton.outlined(
                  label: 'Back to home',
                  onPressed: () => _home(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
