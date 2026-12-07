import 'package:flutter/material.dart';

import '../../shared/constants/app_constants.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_scaffold.dart';
import '../../shared/widgets/responsive_grid.dart';
import '../../shared/widgets/section_heading.dart';
import '../controllers/personnel_dashboard_controller.dart';
import '../services/dashboard_source.dart';
import '../services/incident_report_source.dart';
import 'widgets/function_row.dart';
import 'widgets/refresh_gate.dart';
import 'widgets/officer_greeting.dart';
import 'widgets/report_list_card.dart';
import 'widgets/stat_tile.dart';

/// Figma 5.1 Dashboard (Authorized Personnel). Shows sample data, or backend
/// data when the sources are switched to the Http ones.
class PersonnelDashboardView extends StatelessWidget {
  const PersonnelDashboardView({super.key});

  @override
  Widget build(BuildContext context) => RefreshGate(
    sources: const [dashboardSource, incidentReportSource],
    builder: (_) => const _PersonnelDashboardBody(),
  );
}

class _PersonnelDashboardBody extends StatefulWidget {
  const _PersonnelDashboardBody();

  @override
  State<_PersonnelDashboardBody> createState() =>
      _PersonnelDashboardBodyState();
}

class _PersonnelDashboardBodyState extends State<_PersonnelDashboardBody> {
  late final PersonnelDashboardController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PersonnelDashboardController(Navigator.of(context));
  }

  @override
  Widget build(BuildContext context) {
    return PersonnelScaffold(
      selectedTab: PersonnelTab.home,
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
                OfficerGreeting(
                  officer: _controller.officer,
                  onNotifications: _controller.openNotifications,
                  unreadCount: _controller.unreadNotificationCount,
                ),
                const SizedBox(height: 4),
                StatGrid(counts: _controller.statusCounts),
                // Figma 5.1: the functions, then the latest reports.
                const SectionHeading(title: 'Administrative Functions'),
                _buildFunctions(),
                SectionHeading(
                  title: 'Latest Submitted',
                  trailing: SectionLink(
                    label: 'See All',
                    onTap: _controller.openReports,
                  ),
                ),
                _buildLatestReports(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Stacked on phones, two by two on wider windows.
  Widget _buildFunctions() {
    return ResponsiveGrid(
      spacing: 10,
      minItemWidth: 340,
      maxColumns: 2,
      children: [
        FunctionRow(
          title: 'View & Review Reports',
          description: 'Screen, verify, request info or reject',
          iconPath: 'assets/icons/function_reports.png',
          onTap: _controller.openReports,
        ),
        FunctionRow(
          title: 'Manage Incident Records',
          description: 'Search and open stored report records',
          iconPath: 'assets/icons/function_records.png',
          onTap: _controller.openRecords,
        ),
        FunctionRow(
          title: 'Identify Related Incidents',
          description: 'Possible connections by contact number',
          iconPath: 'assets/icons/function_related.png',
          onTap: _controller.openRelated,
        ),
        FunctionRow(
          title: 'Manage Evidence & Access',
          description: 'Open evidence and set who can view it',
          iconPath: 'assets/icons/function_access.png',
          onTap: _controller.openAccess,
        ),
      ],
    );
  }

  Widget _buildLatestReports() {
    return ResponsiveGrid(
      // Figma: 10 px between the latest reports.
      spacing: 10,
      minItemWidth: 360,
      children: [
        for (final report in _controller.latestReports)
          // Same card as 5.2.
          ReportListCard(
            key: ValueKey(report.reference),
            report: report,
            onTap: () => _controller.reviewReport(report),
          ),
      ],
    );
  }
}
