import 'package:flutter/material.dart';

import '../../shared/constants/app_constants.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../../shared/widgets/section_heading.dart';
import '../controllers/report_detail_controller.dart';
import '../models/report_details.dart';
import 'widgets/evidence_tile.dart';
import 'widgets/action_button.dart';
import 'widgets/bottom_action_bar.dart';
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
        // The space between the top of the screen and the navigation.
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isBarFixed = BottomActionBar.fits(
              context,
              actions: _actions,
              width: constraints.maxWidth,
              height: constraints.maxHeight,
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The report scrolls on its own and ends above the bar.
                Expanded(child: _buildContent(isBarFixed: isBarFixed)),
                if (isBarFixed)
                  BottomActionBar(
                    semanticLabel: _actionsLabel,
                    actions: _actions,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Report details and evidence. On short screens the actions follow them.
  Widget _buildContent({required bool isBarFixed}) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.personnelPadding,
        8,
        AppConstants.personnelPadding,
        16,
      ),
      child: PersonnelContentWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Figma 5.3: the arrow is Back to Home. It opens the dashboard,
            // not the list this report was opened from.
            PersonnelTopBar(
              title: _controller.report.reference,
              onBack: _controller.goHome,
              backLabel: 'Back to Home',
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
            if (!isBarFixed)
              BottomActionBar.inline(
                semanticLabel: _actionsLabel,
                actions: _actions,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEvidence() {
    return EvidenceTileRow(
      labels: _controller.details.evidenceLabels,
      // Figma 5.3: three tiles and no "+1 more"; Review all opens every file.
      moreCount: 0,
    );
  }

  /// Read by screen readers. The heading is not shown.
  static const String _actionsLabel = 'Review actions';

  /// The main action first, then the others by importance.
  List<ActionButton> get _actions => [
    ActionButton(
      label: 'Verify Report',
      kind: ActionKind.primary,
      onTap: _controller.verifyReport,
    ),
    ActionButton(
      label: 'Request Additional Information',
      onTap: _controller.requestInformation,
    ),
    ActionButton(
      label: 'Reject Report',
      kind: ActionKind.destructive,
      onTap: _controller.rejectReport,
    ),
    ActionButton(
      label: 'View incident history',
      kind: ActionKind.quiet,
      onTap: _controller.viewHistory,
    ),
  ];
}
