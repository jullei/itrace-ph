import 'package:flutter/material.dart';

import '../../shared/constants/app_constants.dart';
import '../../shared/constants/personnel_sizes.dart';
import '../../shared/widgets/info_pill.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_scaffold.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../../shared/widgets/section_heading.dart';
import '../controllers/incident_management_controller.dart';
import '../models/incident_details.dart';
import 'widgets/assignment_card.dart';
import 'widgets/categorization_card.dart';
import 'widgets/incident_summary_card.dart';
import 'widgets/labelled_box.dart';
import 'widgets/action_button.dart';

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
    return PersonnelScaffold(
      selectedTab: PersonnelTab.records,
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PersonnelTopBar(
                  title: 'Incident Management',
                  onBack: _controller.goBack,
                  onHome: _controller.goHome,
                ),
                IncidentSummaryCard(record: _controller.record),
                const SizedBox(height: PersonnelSizes.space12),
                LabelledBox(
                  label: 'Incident status',
                  value: _controller.record.report.status.label,
                ),
                // Actions come first, so Resolve shows without scrolling.
                const SizedBox(height: PersonnelSizes.space16),
                ..._buildActions(),
                const SectionHeading(title: 'Categorization'),
                CategorizationCard(
                  record: _controller.record,
                  details: _controller.details,
                ),
                const SectionHeading(
                  title: 'Assignment',
                  trailing: InfoPill(label: 'Internal'),
                ),
                AssignmentCard(
                  details: _controller.details,
                  onReassign: _controller.reassign,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Resolve first, then the other actions by importance.
  List<Widget> _buildActions() {
    return [
      ActionButton(
        label: 'Resolve Incident',
        kind: ActionKind.primary,
        onTap: _controller.resolve,
      ),
      const SizedBox(height: PersonnelSizes.space8),
      ActionPair(
        first: ActionButton(
          label: 'Internal notes',
          onTap: _controller.openNotes,
        ),
        second: ActionButton(
          label: 'Monitor progress',
          onTap: _controller.monitorProgress,
        ),
      ),
      const SizedBox(height: PersonnelSizes.space8),
      ActionButton(
        label: 'Incident history',
        kind: ActionKind.quiet,
        onTap: _controller.viewHistory,
      ),
    ];
  }
}
