import 'package:flutter/material.dart';

import '../../shared/constants/app_constants.dart';
import '../../shared/widgets/info_pill.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../../shared/widgets/section_heading.dart';
import '../controllers/incident_management_controller.dart';
import '../models/incident_details.dart';
import 'widgets/assignment_card.dart';
import 'widgets/categorization_card.dart';
import 'widgets/incident_summary_card.dart';
import 'widgets/labelled_box.dart';
import 'widgets/personnel_button.dart';

/// Figma 5.6 Incident Management.
///
/// Read-only demonstration with static sample data.
class IncidentManagementView extends StatefulWidget {
  const IncidentManagementView({super.key, required this.details});

  final IncidentDetails details;

  @override
  State<IncidentManagementView> createState() => _IncidentManagementViewState();
}

class _IncidentManagementViewState extends State<IncidentManagementView> {
  // Figma uses tighter headings on this screen.
  static const EdgeInsets _headingPadding = EdgeInsets.only(top: 8, bottom: 4);

  late final IncidentManagementController _controller;

  @override
  void initState() {
    super.initState();
    _controller = IncidentManagementController(
      Navigator.of(context),
      widget.details,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: PersonnelBottomNav(
        selectedTab: PersonnelTab.records,
        onSelect: _controller.openTab,
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.personnelPadding,
            4,
            AppConstants.personnelPadding,
            16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Figma uses a tighter top bar on this screen.
              PersonnelTopBar(
                title: 'Incident Management',
                padding: const EdgeInsets.only(top: 4, bottom: 6),
                onBack: _controller.goBack,
              ),
              IncidentSummaryCard(record: _controller.record),
              const SizedBox(height: 4),
              LabelledBox(
                label: 'Incident status',
                value: _controller.record.report.status.label,
                isSelect: true,
              ),
              const SectionHeading(
                title: 'Categorization',
                padding: _headingPadding,
              ),
              CategorizationCard(
                record: _controller.record,
                details: _controller.details,
              ),
              const SectionHeading(
                title: 'Assignment',
                trailing: InfoPill(label: 'Internal'),
                padding: _headingPadding,
              ),
              AssignmentCard(
                details: _controller.details,
                onReassign: _controller.reassign,
              ),
              const SizedBox(height: 10),
              _buildButtonRow(
                PersonnelButton.outlined(
                  label: 'Internal notes',
                  onTap: _controller.openNotes,
                ),
                PersonnelButton.outlined(
                  label: 'Monitor progress',
                  onTap: _controller.monitorProgress,
                ),
              ),
              const SizedBox(height: 8),
              _buildButtonRow(
                PersonnelButton(
                  label: 'Resolve Incident',
                  onTap: _controller.resolve,
                ),
                PersonnelButton.outlined(
                  label: 'Incident history',
                  onTap: _controller.viewHistory,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildButtonRow(Widget left, Widget right) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Expanded(child: left),
        Expanded(child: right),
      ],
    );
  }
}
