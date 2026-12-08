import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/constants/personnel_sizes.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_scaffold.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../controllers/record_details_controller.dart';
import '../models/incident_record.dart';
import '../models/report_details.dart';
import '../services/dashboard_source.dart';
import 'report_history_view.dart';
import 'widgets/evidence_card.dart';
import 'widgets/record_summary_card.dart';
import 'widgets/reporter_card.dart';

/// Figma 5.20 Record Details: one incident record, opened from Incident
/// Records with "Open record".
///
/// Read-only. The page has no review actions: a Verified report is resolved
/// from its Report Details, under the Reports tab.
class RecordDetailsView extends StatefulWidget {
  const RecordDetailsView({super.key, required this.record});

  final IncidentRecord record;

  /// Figma's note under the title, as two parts: the first is bold.
  static const String noteTitle = 'Read-only record.';
  static const String noteMessage = 'Final outcomes can’t be edited.';

  @override
  State<RecordDetailsView> createState() => _RecordDetailsViewState();
}

class _RecordDetailsViewState extends State<RecordDetailsView> {
  late final RecordDetailsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = RecordDetailsController(Navigator.of(context), widget.record);
  }

  @override
  Widget build(BuildContext context) {
    final IncidentRecord record = _controller.record;
    final ReportDetails? details = _controller.details;

    final Widget summary = RecordSummaryCard(
      record: record,
      statusDate: _controller.statusDate,
    );
    final List<Widget> sideCards = [
      if (details != null) ...[
        ReporterCard(
          name: record.report.reporterName,
          details: details,
          officerCity: dashboardSource.officer.city,
        ),
        const SizedBox(height: 12),
        // Read-only: no "Manage Access" here.
        EvidenceCard(
          count: record.report.fileCount,
          files: details.evidenceFiles,
          onReviewAll: _controller.reviewEvidence,
        ),
      ],
      _buildHistoryLink(),
    ];

    return PersonnelScaffold(
      selectedTab: PersonnelTab.records,
      // The highlighted Records tab goes back to the list of records.
      isSelectedTappable: true,
      onSelect: _controller.openTab,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppConstants.personnelPadding,
            PersonnelContentWidth.topPaddingOf(context, phone: 8),
            AppConstants.personnelPadding,
            16,
          ),
          child: PersonnelContentWidth(
            wide: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PersonnelTopBar(
                  title: record.incidentNumber,
                  onBack: _controller.goBack,
                  onHome: _controller.goHome,
                ),
                const _ReadOnlyNote(),
                const SizedBox(height: 12),
                // Phones: one column, as in Figma. Wider pages: the record
                // on the left; the Reporting User, evidence and history
                // beside it, like Report Details.
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < 840) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          summary,
                          const SizedBox(height: 12),
                          ...sideCards,
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: PersonnelSizes.space24,
                      children: [
                        Expanded(flex: 3, child: summary),
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: sideCards,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// "View Incident History", centered under the cards (5.19).
  Widget _buildHistoryLink() {
    final String reference = _controller.record.report.reference;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Center(
        child: Semantics(
          button: true,
          child: InkResponse(
            onTap: () => _controller.openPage(
              MaterialPageRoute<void>(
                builder: (_) => ReportHistoryView(reference: reference),
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Center(
                widthFactor: 1,
                child: Text(
                  'View Incident History',
                  style: AppTextStyles.actionLink.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.burgundy,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Figma 5.20: the grey note that says the record cannot be edited.
class _ReadOnlyNote extends StatelessWidget {
  const _ReadOnlyNote();

  @override
  Widget build(BuildContext context) {
    final TextStyle style = AppTextStyles.meta.copyWith(
      color: AppColors.textMuted,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.softGrey,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const ExcludeSemantics(
            child: Icon(
              Icons.visibility_off_outlined,
              size: 18,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: RecordDetailsView.noteTitle,
                    style: style.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const TextSpan(text: ' ${RecordDetailsView.noteMessage}'),
                ],
              ),
              style: style,
            ),
          ),
        ],
      ),
    );
  }
}
