import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_scaffold.dart';
import '../../shared/widgets/responsive_grid.dart';
import '../controllers/incident_reports_controller.dart';
import '../models/incident_report.dart';
import '../models/report_filter.dart';
import '../services/incident_report_source.dart';
import 'widgets/refresh_gate.dart';
import 'widgets/report_filter_chip.dart';
import 'widgets/back_to_home_title.dart';
import 'widgets/report_list_card.dart';
import 'widgets/report_search_field.dart';

/// Figma 5.2 Incident Reports. Shows sample data, or backend data when the
/// source is switched to the Http one.
class IncidentReportsView extends StatelessWidget {
  const IncidentReportsView({super.key});

  @override
  Widget build(BuildContext context) => RefreshGate(
    sources: const [incidentReportSource],
    builder: (_) => const _IncidentReportsBody(),
  );
}

class _IncidentReportsBody extends StatefulWidget {
  const _IncidentReportsBody();

  @override
  State<_IncidentReportsBody> createState() => _IncidentReportsBodyState();
}

class _IncidentReportsBodyState extends State<_IncidentReportsBody> {
  late final IncidentReportsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = IncidentReportsController(Navigator.of(context));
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
      onSelect: _controller.openTab,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          // Figma: the Back to Home arrow is 4 px from the top.
          padding: EdgeInsets.fromLTRB(
            AppConstants.personnelPadding,
            PersonnelContentWidth.topPaddingOf(context, phone: 4),
            AppConstants.personnelPadding,
            16,
          ),
          child: PersonnelContentWidth(
            wide: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BackToHomeTitle(
                  title: 'Incident Reports',
                  subtitle: 'Review and manage submitted reports',
                  onBackToHome: _controller.goHome,
                ),
                const SizedBox(height: 10),
                ReportSearchField(
                  onChanged: _controller.search,
                  hint: 'Reference number, Title, Reporting User, Category',
                ),
                // Rebuilds the chips and cards when the filter or search changes.
                ListenableBuilder(
                  listenable: _controller,
                  builder: (context, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [_buildFilterChips(), _buildReports()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    // The chips include the space above and below them.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 6,
        children: [
          for (final filter in ReportFilter.values)
            ReportFilterChip(
              label: filter.label,
              isSelected: filter == _controller.selectedFilter,
              onTap: () => _controller.selectFilter(filter),
            ),
        ],
      ),
    );
  }

  Widget _buildReports() {
    final List<IncidentReport> reports = _controller.visibleReports;

    // Figma has no design for an empty list, so this is a plain message.
    if (reports.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(
          'No reports found',
          textAlign: TextAlign.center,
          style: AppTextStyles.small.copyWith(color: AppColors.textMuted),
        ),
      );
    }

    return ResponsiveGrid(
      spacing: ReportListCard.listGap,
      minItemWidth: 360,
      children: [
        for (final report in reports)
          ReportListCard(
            key: ValueKey(report.reference),
            report: report,
            onTap: () => _controller.reviewReport(report),
          ),
      ],
    );
  }
}
