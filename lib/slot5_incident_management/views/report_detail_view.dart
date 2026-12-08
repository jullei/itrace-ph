import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/constants/personnel_sizes.dart';
import '../../shared/models/report_status.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_scaffold.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../controllers/report_detail_controller.dart';
import '../services/dashboard_source.dart';
import '../models/report_details.dart';
import 'reject_report_view.dart';
import 'report_history_view.dart';
import 'request_information_view.dart';
import 'resolve_report_view.dart';
import 'widgets/action_error_banner.dart';
import 'widgets/evidence_card.dart';
import 'widgets/action_button.dart';
import 'widgets/bottom_action_bar.dart';
import 'widgets/report_summary_card.dart';
import 'widgets/reporter_card.dart';

/// Figma 5.3 Report Detail (and 5.3b once review has started).
///
/// Shows sample data. With the backend action source the buttons follow the
/// report's status, and loading and the API's errors show on screen.
class ReportDetailView extends StatefulWidget {
  const ReportDetailView({super.key, required this.details, this.demoStatus});

  final ReportDetails details;

  /// Demonstration only: shows the report as 5.3b (Under Review) after a
  /// Sample Start Review. Null for the real status.
  final ReportStatus? demoStatus;

  @override
  State<ReportDetailView> createState() => _ReportDetailViewState();
}

class _ReportDetailViewState extends State<ReportDetailView> {
  late final ReportDetailController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ReportDetailController(
      Navigator.of(context),
      widget.details,
      demoStatus: widget.demoStatus,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PersonnelScaffold(
      selectedTab: PersonnelTab.reports,
      // The highlighted Reports tab goes back to the list of reports.
      isSelectedTappable: true,
      onSelect: _controller.openTab,
      body: SafeArea(
        bottom: false,
        // Rebuilds while an action runs and when it fails.
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => LayoutBuilder(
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
                      wide: true,
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// Report details and evidence. On short screens the actions follow them.
  Widget _buildContent({required bool isBarFixed}) {
    final Widget summary = LayoutBuilder(
      builder: (context, constraints) => ReportSummaryCard(
        report: _controller.report,
        details: _controller.details,
        // In the left column of a wide page.
        isWide:
            constraints.maxWidth >= 480 &&
            PersonnelBreakpoints.isWide(context),
      ),
    );
    final List<Widget> sideCards = [
      ReporterCard(
        name: _controller.report.reporterName,
        details: _controller.details,
        officerCity: dashboardSource.officer.city,
      ),
      const SizedBox(height: 12),
      EvidenceCard(
        count: _controller.report.fileCount,
        files: _controller.details.evidenceFiles,
        onManageAccess: _controller.manageAccess,
        onReviewAll: _controller.reviewEvidence,
      ),
      // Bottom row of links (hi-fi 5.3 and 5.3b).
      _buildLinks(),
    ];
    return SingleChildScrollView(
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
            // Figma 5.3: the arrow is Back to Home. It opens the dashboard,
            // not the list this report was opened from.
            PersonnelTopBar(
              title: _controller.report.reference,
              onBack: _controller.goHome,
              backLabel: 'Back to Home',
            ),
            if (_controller.isLoading)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: LinearProgressIndicator(),
              ),
            if (_controller.errorMessage != null)
              ActionErrorBanner(message: _controller.errorMessage!),
            // Phones: one column, as in Figma. Wider pages: the report on
            // the left; the Reporting User, evidence and links beside it.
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
            if (!isBarFixed && _actions.isNotEmpty)
              BottomActionBar.inline(
                semanticLabel: _actionsLabel,
                actions: _actions,
                wide: true,
              ),
          ],
        ),
      ),
    );
  }

  /// "Incident History" on the left, "Related Incidents" on the right.
  Widget _buildLinks() {
    final TextStyle style = AppTextStyles.actionLink.copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: AppColors.burgundy,
    );
    Widget link(String label, VoidCallback onTap) => Semantics(
      button: true,
      child: InkResponse(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Center(widthFactor: 1, child: Text(label, style: style)),
        ),
      ),
    );

    final String reference = _controller.details.reference;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 16,
        children: [
          link(
            'Incident History',
            () => _controller.openPage(
              MaterialPageRoute<void>(
                builder: (_) => ReportHistoryView(reference: reference),
              ),
            ),
          ),
          link('Related Incidents', _controller.openRelated),
        ],
      ),
    );
  }

  /// Read by screen readers. The heading is not shown.
  static const String _actionsLabel = 'Review actions';

  /// The main action first, then the others by importance.
  List<ActionButton> get _actions {
    final String reference = _controller.details.reference;
    final bool idle = !_controller.isLoading;
    final bool isLive = _controller.isLive;

    void openForm(Widget Function() page) => _controller.openActionForm(
      MaterialPageRoute<bool>(builder: (_) => page()),
    );

    ActionButton button(ReportAction action) => switch (action) {
      ReportAction.startReview => ActionButton(
        label: _controller.isLoading ? 'Starting…' : 'Start Review',
        kind: ActionKind.primary,
        minHeight: 52,
        onTap: idle ? _startReview : null,
      ),
      ReportAction.verify => ActionButton(
        label: 'Verify Report',
        kind: ActionKind.primary,
        minHeight: 52,
        onTap: idle ? _controller.verifyReport : null,
      ),
      ReportAction.requestInformation => ActionButton(
        label: 'Request Additional Information',
        minHeight: 43,
        onTap: !idle
            ? null
            : isLive
            ? () => openForm(() => RequestInformationView(reference: reference))
            : _controller.requestInformation,
      ),
      ReportAction.reject => ActionButton(
        label: 'Reject Report',
        kind: ActionKind.destructive,
        minHeight: 43,
        isOnWhite: true,
        onTap: !idle
            ? null
            : isLive
            ? () => openForm(() => RejectReportView(reference: reference))
            : _controller.rejectReport,
      ),
      ReportAction.resolve => ActionButton(
        label: 'Resolve Report',
        kind: ActionKind.primary,
        minHeight: 52,
        onTap: !idle
            ? null
            : isLive
            ? () => openForm(() => ResolveReportView(reference: reference))
            : _controller.resolveReport,
      ),
    };

    return [
      for (final ReportAction a in _controller.availableActions) button(a),
    ];
  }

  /// Start Review (5.3). With the backend the controller reopens the report
  /// as 5.3b after the server confirmed. In the demonstration it opens 5.3b
  /// here, with nothing changed.
  Future<void> _startReview() async {
    final bool done = await _controller.startReview();
    if (!done || _controller.isLive || !mounted) return;
    await _controller.replaceWith(
      MaterialPageRoute<void>(
        builder: (_) => ReportDetailView(
          details: widget.details,
          demoStatus: ReportStatus.underReview,
        ),
      ),
    );
  }
}
