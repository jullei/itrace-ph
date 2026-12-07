import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/constants/personnel_sizes.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_scaffold.dart';
import '../../slot6_access_control_connection_detection/services/slot6_live.dart';
import '../controllers/incident_records_controller.dart';
import '../models/incident_record.dart';
import '../services/incident_record_source.dart';
import 'widgets/action_button.dart';
import 'widgets/back_to_home_title.dart';
import 'widgets/refresh_gate.dart';
import 'widgets/report_list_card.dart';
import 'widgets/report_search_field.dart';

/// Figma 5.10 Incident Records. Shows the officer's city records from the
/// backend, or the static sample records when no backend is set.
class IncidentRecordsView extends StatelessWidget {
  const IncidentRecordsView({super.key});

  @override
  Widget build(BuildContext context) => RefreshGate(
    sources: const [incidentRecordSource],
    builder: (_) => const _IncidentRecordsBody(),
  );
}

class _IncidentRecordsBody extends StatefulWidget {
  const _IncidentRecordsBody();

  @override
  State<_IncidentRecordsBody> createState() => _IncidentRecordsBodyState();
}

class _IncidentRecordsBodyState extends State<_IncidentRecordsBody> {
  late final IncidentRecordsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = IncidentRecordsController(Navigator.of(context));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PersonnelScaffold(
      selectedTab: PersonnelTab.records,
      onSelect: _controller.openTab,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          // Figma: the Back to Home arrow is 4 px from the top.
          padding: const EdgeInsets.fromLTRB(
            AppConstants.personnelPadding,
            4,
            AppConstants.personnelPadding,
            16,
          ),
          child: PersonnelContentWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BackToHomeTitle(
                  title: 'Incident Records',
                  subtitle: 'Verified incidents with an INC- record',
                  onBackToHome: _controller.goHome,
                ),
                const SizedBox(height: 10),
                ReportSearchField(
                  hint: 'Search INC-, ITP- or title',
                  onChanged: _controller.search,
                ),
                if (slot6IsLive) ...[
                  const SizedBox(height: PersonnelSizes.space8),
                  ActionButton(
                    label: 'Search reports in all cities',
                    kind: ActionKind.quiet,
                    onTap: _controller.openSearchAllCities,
                  ),
                ],
                const SizedBox(height: PersonnelSizes.belowSearch),
                // Rebuilds when the search changes.
                ListenableBuilder(
                  listenable: _controller,
                  builder: (context, _) => _buildRecords(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRecords() {
    final List<IncidentRecord> records = _controller.visibleRecords;

    // Figma has no design for an empty list, so this is a plain message.
    if (records.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(
          'No records found',
          textAlign: TextAlign.center,
          style: AppTextStyles.small.copyWith(color: AppColors.textMuted),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ReportListCard.listGap,
      children: [
        for (final record in records)
          ReportListCard(
            key: ValueKey(record.incidentNumber),
            report: record.report,
            incidentNumber: record.incidentNumber,
            actionLabel: 'Open record',
            onTap: () => _controller.openRecord(record),
          ),
      ],
    );
  }
}
