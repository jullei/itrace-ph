import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../controllers/incident_records_controller.dart';
import '../models/incident_record.dart';
import 'widgets/report_list_card.dart';
import 'widgets/report_search_field.dart';

/// Figma 5.10 Incident Records. Shows static sample data.
class IncidentRecordsView extends StatefulWidget {
  const IncidentRecordsView({super.key});

  @override
  State<IncidentRecordsView> createState() => _IncidentRecordsViewState();
}

class _IncidentRecordsViewState extends State<IncidentRecordsView> {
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
            8,
            AppConstants.personnelPadding,
            16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Incident Records',
                style: AppTextStyles.personnelTitle.copyWith(
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Verified incidents with an INC- record',
                style: AppTextStyles.meta.copyWith(color: AppColors.textMuted),
              ),
              const SizedBox(height: 10),
              ReportSearchField(
                hint: 'Search INC-, ITP- or title',
                onChanged: _controller.search,
              ),
              // No gap here: in Figma the first card touches the search box.
              // Rebuilds when the search changes.
              ListenableBuilder(
                listenable: _controller,
                builder: (context, _) => _buildRecords(),
              ),
            ],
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

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12.66,
        children: [
          for (final record in records)
            ReportListCard(
              key: ValueKey(record.incidentNumber),
              report: record.report,
              incidentNumber: record.incidentNumber,
              actionLabel: 'Open record',
              onAction: () => _controller.openRecord(record),
            ),
        ],
      ),
    );
  }
}
