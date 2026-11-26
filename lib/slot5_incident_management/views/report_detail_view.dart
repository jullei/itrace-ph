import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/personnel_sizes.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../../shared/widgets/section_heading.dart';
import '../controllers/report_detail_controller.dart';
import '../models/report_details.dart';
import 'widgets/evidence_tile.dart';
import 'widgets/action_button.dart';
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
              const SectionHeading(title: 'Reporting user'),
              ReporterCard(
                name: _controller.report.reporterName,
                details: _controller.details,
              ),
              SectionHeading(
                title: 'Evidence (${_controller.report.fileCount})',
                trailing: SectionLink(
                  label: 'Review all',
                  onTap: _controller.reviewEvidence,
                ),
              ),
              _buildEvidence(),
              const SectionHeading(title: 'Review actions'),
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
            Expanded(
              child: EvidenceTile(
                label: label,
                textColor: AppColors.deepBurgundy,
              ),
            ),
        ],
      ),
    );
  }

  /// The main action first, then the others by importance.
  List<Widget> _buildActions() {
    return [
      ActionButton(
        label: 'Verify Report',
        kind: ActionKind.primary,
        onTap: _controller.verifyReport,
      ),
      const SizedBox(height: PersonnelSizes.space8),
      ActionButton(
        label: 'Request Additional Information',
        onTap: _controller.requestInformation,
      ),
      const SizedBox(height: PersonnelSizes.space8),
      ActionButton(
        label: 'Reject Report',
        kind: ActionKind.destructive,
        onTap: _controller.rejectReport,
      ),
      const SizedBox(height: PersonnelSizes.space8),
      ActionButton(
        label: 'View incident history',
        kind: ActionKind.quiet,
        onTap: _controller.viewHistory,
      ),
    ];
  }
}
