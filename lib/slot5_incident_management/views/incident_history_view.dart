import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/constants/personnel_sizes.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_scaffold.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../controllers/incident_history_controller.dart';
import '../models/progress_event.dart';
import 'widgets/action_button.dart';
import 'widgets/bottom_action_bar.dart';
import 'widgets/progress_timeline.dart';
import 'widgets/shadow_card.dart';

/// Figma 5.9 Incident History.
///
/// Read-only, with static sample data.
class IncidentHistoryView extends StatefulWidget {
  const IncidentHistoryView({
    super.key,
    required this.incidentNumber,
    required this.events,
  });

  final String incidentNumber;
  final List<ProgressEvent> events;

  @override
  State<IncidentHistoryView> createState() => _IncidentHistoryViewState();
}

class _IncidentHistoryViewState extends State<IncidentHistoryView> {
  late final IncidentHistoryController _controller;

  @override
  void initState() {
    super.initState();
    _controller = IncidentHistoryController(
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
                // The log scrolls on its own and ends above the bar.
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

  /// Header and event log. On short screens the button follows them.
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
              title: 'Incident History',
              onBack: _controller.goBack,
              onHome: _controller.returnToDashboard,
            ),
            _HistoryHeader(controller: _controller),
            // Figma: no heading, 10 below the card.
            const SizedBox(height: 10),
            ProgressTimeline(events: _controller.events),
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
  static const String _actionsLabel = 'History actions';

  List<ActionButton> get _actions => [
    ActionButton(
      label: 'Return to dashboard',
      onTap: _controller.returnToDashboard,
    ),
  ];
}

/// Incident title, report reference and reporter, as in Figma 5.9.
class _HistoryHeader extends StatelessWidget {
  const _HistoryHeader({required this.controller});

  final IncidentHistoryController controller;

  @override
  Widget build(BuildContext context) {
    final report = controller.record.report;

    return MergeSemantics(
      child: ShadowCard(
        padding: PersonnelSizes.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              report.title,
              style: AppTextStyles.itemTitle.copyWith(
                color: AppColors.textDark,
              ),
            ),
            Text(
              '${report.reference} · ${report.reporterName}',
              style: AppTextStyles.meta.copyWith(color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
