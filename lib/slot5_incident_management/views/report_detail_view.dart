import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../controllers/report_detail_controller.dart';
import '../models/report_details.dart';
import 'widgets/evidence_tile.dart';
import 'widgets/personnel_button.dart';
import 'widgets/report_summary_card.dart';
import 'widgets/reporter_card.dart';

/// Figma 5.3 Report Detail, in its only designed state (New).
///
/// Shows static sample data.
class ReportDetailView extends StatefulWidget {
  const ReportDetailView({super.key, required this.details});

  final ReportDetails details;

  @override
  State<ReportDetailView> createState() => _ReportDetailViewState();
}

class _ReportDetailViewState extends State<ReportDetailView> {
  late final ReportDetailController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ReportDetailController(Navigator.of(context), widget.details);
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
                title: _controller.report.reference,
                onBack: _controller.goBack,
              ),
              ReportSummaryCard(
                report: _controller.report,
                details: _controller.details,
              ),
              const _SectionHeading(title: 'Reporting user'),
              ReporterCard(
                name: _controller.report.reporterName,
                details: _controller.details,
              ),
              _SectionHeading(
                title: 'Evidence (${_controller.report.fileCount})',
                onReviewAll: _controller.reviewEvidence,
              ),
              _buildEvidence(),
              const _SectionHeading(title: 'Review actions'),
              ..._buildActions(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEvidence() {
    // IntrinsicHeight keeps the tiles equally tall if a label wraps.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          for (final label in _controller.details.evidenceLabels)
            Expanded(child: EvidenceTile(label: label)),
        ],
      ),
    );
  }

  List<Widget> _buildActions() {
    return [
      PersonnelButton.outlined(
        label: 'Request Additional Information',
        onTap: _controller.requestInformation,
      ),
      const SizedBox(height: 8),
      PersonnelButton.outlined(
        label: 'Reject Report',
        onTap: _controller.rejectReport,
      ),
      const SizedBox(height: 8),
      PersonnelButton(label: 'Verify Report', onTap: _controller.verifyReport),
      const SizedBox(height: 10),
      PersonnelButton.outlined(
        label: 'View incident history',
        onTap: _controller.viewHistory,
      ),
    ];
  }
}

/// Section title with an optional "Review all" link.
class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, this.onReviewAll});

  final String title;
  final VoidCallback? onReviewAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: AppTextStyles.itemTitle.copyWith(
                color: AppColors.textDark,
              ),
            ),
          ),
          if (onReviewAll != null)
            Semantics(
              button: true,
              child: InkWell(
                onTap: onReviewAll,
                child: Text(
                  'Review all',
                  style: AppTextStyles.actionLink.copyWith(
                    color: AppColors.burgundy,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
