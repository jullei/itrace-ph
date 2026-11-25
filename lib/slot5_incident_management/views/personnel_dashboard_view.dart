import 'package:flutter/material.dart';

import '../../shared/constants/app_constants.dart';
import '../../shared/widgets/info_pill.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/section_heading.dart';
import '../controllers/personnel_dashboard_controller.dart';
import '../models/dashboard_summary.dart';
import 'widgets/function_row.dart';
import 'widgets/officer_greeting.dart';
import 'widgets/report_card.dart';
import 'widgets/stat_tile.dart';

/// Figma 5.1 Dashboard (Authorized Personnel). Shows static sample data.
class PersonnelDashboardView extends StatefulWidget {
  const PersonnelDashboardView({super.key});

  @override
  State<PersonnelDashboardView> createState() => _PersonnelDashboardViewState();
}

class _PersonnelDashboardViewState extends State<PersonnelDashboardView> {
  late final PersonnelDashboardController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PersonnelDashboardController(Navigator.of(context));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: PersonnelBottomNav(
        selectedTab: PersonnelTab.home,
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
              OfficerGreeting(
                officer: _controller.officer,
                onNotifications: _controller.openNotifications,
              ),
              const Align(
                alignment: Alignment.centerLeft,
                child: InfoPill(label: 'Authorized Personnel'),
              ),
              const SizedBox(height: 12),
              _buildStatTiles(),
              const SectionHeading(title: 'Administrative functions'),
              _buildFunctions(),
              SectionHeading(
                title: 'Latest submitted',
                trailing: SectionLink(
                  label: 'See all',
                  onTap: _controller.openReports,
                ),
              ),
              _buildLatestReports(),
            ],
          ),
        ),
      ),
    );
  }

  /// Two tiles per row.
  Widget _buildStatTiles() {
    final List<StatusCount> counts = _controller.statusCounts;

    return Column(
      spacing: 8,
      children: [
        for (int i = 0; i < counts.length; i += 2)
          // IntrinsicHeight keeps both tiles equally tall if a label wraps.
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                for (final count in counts.skip(i).take(2))
                  Expanded(child: StatTile(statusCount: count)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildFunctions() {
    return Column(
      spacing: 10,
      children: [
        FunctionRow(
          title: 'View & Review Reports',
          description: 'Verify or flag submitted reports',
          iconPath: 'assets/icons/function_reports.png',
          onTap: _controller.openReports,
        ),
        FunctionRow(
          title: 'Manage Incident Records',
          description: 'Categorize, assign and update status',
          iconPath: 'assets/icons/function_records.png',
          onTap: _controller.openRecords,
        ),
        FunctionRow(
          title: 'Identify Related Incidents',
          description: 'Find and link similar reports',
          iconPath: 'assets/icons/function_related.png',
          onTap: _controller.openRelated,
        ),
        FunctionRow(
          title: 'Manage Evidence & Access',
          description: 'Set evidence and personnel permissions',
          iconPath: 'assets/icons/function_access.png',
          onTap: _controller.openAccess,
        ),
      ],
    );
  }

  Widget _buildLatestReports() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        for (final report in _controller.latestReports)
          ReportCard(
            report: report,
            onReview: () => _controller.reviewReport(report),
          ),
      ],
    );
  }
}
