import 'package:flutter/material.dart';

import '../../shared/constants/app_constants.dart';
import '../../shared/constants/personnel_sizes.dart';
import '../../shared/widgets/demo_note.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_scaffold.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../../slot5_incident_management/models/evidence_file.dart';
import '../../slot5_incident_management/views/widgets/evidence_preview_sheet.dart';
import '../controllers/report_access_controller.dart';
import '../models/evidence_item.dart';
import '../services/slot6_live.dart';
import '../models/report_access.dart';
import 'widgets/access_note_card.dart';
import 'widgets/cross_city_notice.dart';
import 'widgets/evidence_viewer_card.dart';
import 'widgets/incident_details_card.dart';
import 'widgets/report_header_card.dart';
import 'widgets/reporter_card.dart';
import 'widgets/view_evidence_button.dart';

/// Figma 6.7 (reporter shown) and 6.8 (anonymous reporter): a report as an
/// officer sees it. The report's data decides which one is shown.
class ReportAccessView extends StatefulWidget {
  const ReportAccessView({super.key, required this.report, this.clock});

  final ReportAccess report;

  /// Tells the time the screen opened. The real clock when null.
  final DateTime Function()? clock;

  /// Replaces Figma's encryption and audit-trail claims.
  static const String demoNote =
      'Demo only. Nothing is encrypted, and this view is not logged or saved.';

  @override
  State<ReportAccessView> createState() => _ReportAccessViewState();
}

class _ReportAccessViewState extends State<ReportAccessView> {
  late final ReportAccessController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ReportAccessController(
      Navigator.of(context),
      widget.report,
      clock: widget.clock,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Opens Slot 5's preview sheet: no file, and Download stays disabled.
  void _openPreview() => _controller.openPreview(
    show: (EvidenceItem item) => EvidencePreviewSheet.show(
      context,
      EvidenceFile(
        name: item.fileName,
        type: item.kind.typeLabel,
        // Figma gives no upload date; the sheet does not show it.
        uploadedLabel: widget.report.longDate,
        storageKey: item.storageKey,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final ReportAccess report = widget.report;

    return PersonnelScaffold(
      // Figma 6.7 and 6.8 select Reports, as 5.3 Report Detail does.
      selectedTab: PersonnelTab.reports,
      // The highlighted Reports tab goes back to the list of reports.
      isSelectedTappable: true,
      onSelect: _controller.openTab,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.personnelPadding,
            8,
            AppConstants.personnelPadding,
            16,
          ),
          child: PersonnelContentWidth(
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: PersonnelSizes.space12,
                children: [
                  PersonnelTopBar(
                    title: 'Report Details',
                    onBack: _controller.goBack,
                    onHome: _controller.goHome,
                  ),
                  ReportHeaderCard(report: report),
                  ...report.isAnonymous
                      ? _anonymousSections(report)
                      : _visibleSections(report),
                  if (!slot6IsLive)
                    const DemoNote(message: ReportAccessView.demoNote),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Figma 6.7, in order.
  List<Widget> _visibleSections(ReportAccess report) => [
    IncidentDetailsCard(report: report, label: 'Incident details'),
    ReporterCard(reporter: report.reporter),
    if (report.evidence.isNotEmpty)
      EvidenceViewerCard(
        items: report.evidence,
        selectedIndex: _controller.selectedIndex,
        filesLabel: report.filesLabel,
        onSelect: _controller.select,
        onOpen: _openPreview,
      ),
    AccessNoteCard(note: _controller.accessNote),
  ];

  /// Figma 6.8, in order. Its "reporter's own view" panel is a designer's
  /// comparison and is not part of the officer's screen.
  List<Widget> _anonymousSections(ReportAccess report) => [
    const CrossCityNotice(),
    ReporterCard(reporter: report.reporter),
    IncidentDetailsCard(report: report, label: 'Incident details · Visible'),
    ViewEvidenceButton(
      filesLabel: report.filesLabel,
      onTap: _controller.viewEvidence,
    ),
  ];
}
