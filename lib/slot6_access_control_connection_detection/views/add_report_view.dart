import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/constants/personnel_sizes.dart';
import '../../shared/constants/personnel_text_styles.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../../slot5_incident_management/views/widgets/action_button.dart';
import '../../slot5_incident_management/views/widgets/action_error_banner.dart';
import '../../slot5_incident_management/views/widgets/shadow_card.dart';
import '../controllers/add_report_controller.dart';
import '../models/addable_report.dart';
import '../models/incident_case.dart';

/// Add Report: pick a Verified report to put into a case.
///
/// There is no Figma for this screen, so it reuses the Slot 6 cards and
/// buttons. Closes with the updated [IncidentCase] after an add, or with
/// nothing when the officer goes back.
class AddReportView extends StatefulWidget {
  const AddReportView({super.key, required this.caseNumber, this.controller});

  final String caseNumber;

  /// For tests. The screen makes its own when null.
  final AddReportController? controller;

  @override
  State<AddReportView> createState() => _AddReportViewState();
}

class _AddReportViewState extends State<AddReportView> {
  late final AddReportController _controller;
  final TextEditingController _query = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? AddReportController(widget.caseNumber);
    _controller.search('');
  }

  @override
  void dispose() {
    _query.dispose();
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  Future<void> _add(AddableReport report) async {
    final NavigatorState navigator = Navigator.of(context);
    final IncidentCase? updated = await _controller.add(report.reference);
    if (updated != null && mounted) navigator.pop(report.reference);
  }

  @override
  Widget build(BuildContext context) {
    final OutlineInputBorder border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(PersonnelSizes.controlRadius),
      borderSide: const BorderSide(color: AppColors.textMuted, width: 1.2),
    );
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.personnelPadding,
            8,
            AppConstants.personnelPadding,
            16,
          ),
          child: PersonnelContentWidth(
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: PersonnelSizes.space12,
                children: [
                  PersonnelTopBar(
                    title: 'Add Report',
                    onBack: () => Navigator.of(context).maybePop(),
                  ),
                  Text(
                    'Only Verified reports of your city that are in no case '
                    'can be added to ${widget.caseNumber}.',
                    style: AppTextStyles.meta.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  Semantics(
                    label: 'Search by reference number',
                    child: TextField(
                      controller: _query,
                      onChanged: _controller.search,
                      textInputAction: TextInputAction.search,
                      style: AppTextStyles.description.copyWith(
                        color: AppColors.textDark,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search by reference, e.g. ITP-2026-0011',
                        hintStyle: PersonnelTextStyles.meta.copyWith(
                          color: AppColors.textMuted,
                        ),
                        prefixIcon: const Icon(Icons.search_rounded),
                        filled: true,
                        fillColor: AppColors.pureWhite,
                        border: border,
                        enabledBorder: border,
                        focusedBorder: border.copyWith(
                          borderSide: const BorderSide(
                            color: AppColors.burgundy,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_controller.error != null)
                    ActionErrorBanner(message: _controller.error!),
                  if (_controller.isLoading && _controller.reports.isEmpty)
                    const Center(child: CircularProgressIndicator())
                  else if (_controller.reports.isEmpty &&
                      _controller.error == null)
                    Text(
                      'No Verified reports found.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.meta.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  for (final AddableReport report in _controller.reports)
                    _AddableRow(
                      report: report,
                      isAdding: _controller.adding == report.reference,
                      isBusy: _controller.adding != null,
                      onAdd: () => _add(report),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AddableRow extends StatelessWidget {
  const _AddableRow({
    required this.report,
    required this.isAdding,
    required this.isBusy,
    required this.onAdd,
  });

  final AddableReport report;
  final bool isAdding;
  final bool isBusy;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final String? reason = report.reason;
    return ShadowCard(
      padding: PersonnelSizes.space12,
      radius: PersonnelSizes.cardRadius,
      border: const BorderSide(color: AppColors.softGrey),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            report.reference,
            style: PersonnelTextStyles.cardTitle.copyWith(
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: PersonnelSizes.space4),
          Text(
            [
              report.title ?? 'Details limited',
              report.city,
              report.dateLabel,
            ].where((s) => s.isNotEmpty).join(' · '),
            style: PersonnelTextStyles.meta.copyWith(
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: PersonnelSizes.space12),
          ActionButton(
            label: isAdding ? 'Adding…' : (reason ?? 'Add to case'),
            kind: ActionKind.primary,
            onTap: reason == null && !isBusy ? onAdd : null,
          ),
        ],
      ),
    );
  }
}
