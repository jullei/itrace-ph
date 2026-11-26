import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/constants/personnel_sizes.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../controllers/incident_reports_controller.dart';
import '../models/incident_report.dart';
import '../models/report_filter.dart';
import 'widgets/report_filter_chip.dart';
import 'widgets/report_list_card.dart';
import 'widgets/report_search_field.dart';

/// Figma 5.2 Incident Reports. Shows static sample data.
class IncidentReportsView extends StatefulWidget {
  const IncidentReportsView({super.key});

  @override
  State<IncidentReportsView> createState() => _IncidentReportsViewState();
}

class _IncidentReportsViewState extends State<IncidentReportsView> {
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
          child: PersonnelContentWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Incident Reports',
                  style: AppTextStyles.personnelTitle.copyWith(
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Review and manage submitted reports',
                  style: AppTextStyles.meta.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 10),
                ReportSearchField(onChanged: _controller.search),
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PersonnelSizes.listGap,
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
