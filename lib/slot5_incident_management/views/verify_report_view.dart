import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../controllers/verify_report_controller.dart';
import '../models/incident_report.dart';
import '../models/report_details.dart';
import '../models/verification_check.dart';
import 'widgets/checklist_row.dart';
import 'widgets/personnel_button.dart';
import 'widgets/shadow_card.dart';
import 'widgets/verify_confirm_sheet.dart';
import 'widgets/verify_success_sheet.dart';

/// Figma 5.5 Verify Report.
///
/// Frontend demonstration with static sample data. It verifies nothing.
class VerifyReportView extends StatefulWidget {
  const VerifyReportView({super.key, required this.details});

  final ReportDetails details;

  @override
  State<VerifyReportView> createState() => _VerifyReportViewState();
}

class _VerifyReportViewState extends State<VerifyReportView> {
  late final VerifyReportController _controller;

  @override
  void initState() {
    super.initState();
    _controller = VerifyReportController(Navigator.of(context), widget.details);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _verify() {
    final IncidentReport report = _controller.report;

    _controller.verify(
      confirm: () => VerifyConfirmSheet.show(context, report.reporterName),
      showSuccess: () async =>
          mounted && await VerifySuccessSheet.show(context, report),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: PersonnelBottomNav(
        selectedTab: PersonnelTab.reports,
        onSelect: _controller.openTab,
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.personnelPadding,
            8,
            AppConstants.personnelPadding,
            16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PersonnelTopBar(
                title: 'Verify Report',
                onBack: _controller.goBack,
              ),
              _SummaryCard(report: _controller.report),
              Padding(
                padding: const EdgeInsets.only(top: 16, bottom: 8),
                child: Text(
                  'Verification checklist',
                  style: AppTextStyles.itemTitle.copyWith(
                    color: AppColors.textDark,
                  ),
                ),
              ),
              // Rebuilds when a check changes.
              ListenableBuilder(
                listenable: _controller,
                builder: (context, _) => _buildChecklist(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChecklist() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Column(
          spacing: 10,
          children: [
            for (final check in VerificationCheck.values)
              ChecklistRow(
                label: check.label,
                isChecked: _controller.isChecked(check),
                onTap: () => _controller.toggle(check),
              ),
          ],
        ),
        const SizedBox(height: 8),
        PersonnelButton(
          label: 'Verify Incident',
          isGreyWhenDisabled: true,
          onTap: _controller.isComplete ? _verify : null,
        ),
        if (!_controller.isComplete) ...[
          const SizedBox(height: 8),
          Text(
            'Complete every check to continue',
            textAlign: TextAlign.center,
            style: AppTextStyles.actionLink.copyWith(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ],
    );
  }
}

/// Title, reference, reporter and evidence count.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.report});

  final IncidentReport report;

  @override
  Widget build(BuildContext context) {
    return ShadowCard(
      padding: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            report.title,
            style: AppTextStyles.itemTitle.copyWith(color: AppColors.textDark),
          ),
          Text(
            '${report.reference} · ${report.reporterName} · '
            '${report.fileCount} evidence files',
            style: AppTextStyles.meta.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
