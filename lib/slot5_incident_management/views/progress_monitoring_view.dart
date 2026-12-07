import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/constants/personnel_sizes.dart';
import '../../shared/widgets/demo_note.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_scaffold.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../../shared/widgets/section_heading.dart';
import '../../shared/widgets/status_pill.dart';
import '../controllers/progress_monitoring_controller.dart';
import '../models/progress_event.dart';
import 'widgets/action_button.dart';
import 'widgets/bottom_action_bar.dart';
import 'widgets/progress_timeline.dart';
import 'widgets/shadow_card.dart';

/// Figma 5.8 Progress Monitoring.
///
/// Read-only demonstration with static sample data.
class ProgressMonitoringView extends StatefulWidget {
  const ProgressMonitoringView({
    super.key,
    required this.incidentNumber,
    required this.events,
  });

  final String incidentNumber;
  final List<ProgressEvent> events;

  @override
  State<ProgressMonitoringView> createState() => _ProgressMonitoringViewState();
}

class _ProgressMonitoringViewState extends State<ProgressMonitoringView> {
  late final ProgressMonitoringController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ProgressMonitoringController(
      Navigator.of(context),
      widget.events,
      widget.incidentNumber,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PersonnelScaffold(
      selectedTab: PersonnelTab.records,
      onSelect: _controller.openTab,
      body: SafeArea(
        bottom: false,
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
                // The timeline scrolls on its own and ends above the bar.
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

  /// Header and timeline. On short screens the button follows them.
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
            PersonnelTopBar(
              title: 'Progress Monitoring',
              onBack: _controller.goBack,
              onHome: _controller.goHome,
            ),
            _IncidentHeader(controller: _controller),
            const SectionHeading(title: 'Timeline'),
            ProgressTimeline(events: _controller.events),
            const SizedBox(height: PersonnelSizes.space16),
            const DemoNote(
              message: 'Demo only. Progress cannot be updated or saved.',
            ),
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

  /// Read by screen readers.
  static const String _actionsLabel = 'Progress actions';

  /// Disabled: progress cannot be updated or saved yet.
  List<ActionButton> get _actions => const [
    ActionButton(
      label: 'Update Incident Progress',
      kind: ActionKind.primary,
      onTap: null,
    ),
  ];
}

/// Incident title, number and status.
class _IncidentHeader extends StatelessWidget {
  const _IncidentHeader({required this.controller});

  final ProgressMonitoringController controller;

  @override
  Widget build(BuildContext context) {
    return ShadowCard(
      padding: PersonnelSizes.cardPadding,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  controller.record.report.title,
                  style: AppTextStyles.itemTitle.copyWith(
                    color: AppColors.textDark,
                  ),
                ),
                Text(
                  controller.record.incidentNumber,
                  style: AppTextStyles.meta.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: PersonnelSizes.space8),
          StatusPill(status: controller.record.report.status),
        ],
      ),
    );
  }
}
