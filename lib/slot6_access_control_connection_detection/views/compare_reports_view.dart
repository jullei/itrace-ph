import 'package:flutter/material.dart';

import '../../shared/constants/app_constants.dart';
import '../../shared/constants/personnel_sizes.dart';
import '../../shared/widgets/demo_note.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../../slot5_incident_management/views/widgets/action_button.dart';
import '../controllers/compare_reports_controller.dart';
import '../models/report_comparison.dart';
import '../services/slot6_live.dart';
import 'related_links_session_holder.dart';
import 'widgets/compare_header_card.dart';
import 'widgets/comparison_table.dart';
import 'widgets/confirm_link_sheet.dart';
import 'widgets/decision_buttons.dart';
import 'widgets/dismiss_reason_sheet.dart';
import 'widgets/report_pair_tiles.dart';

/// Figma 6.2 Compare Reports. Shows static sample data.
///
/// As in Figma, there is no bottom navigation: Back and Home lead away.
class CompareReportsView extends StatefulWidget {
  const CompareReportsView({super.key, required this.comparison});

  final ReportComparison comparison;

  @override
  State<CompareReportsView> createState() => _CompareReportsViewState();
}

class _CompareReportsViewState extends State<CompareReportsView>
    with RelatedLinksSessionHolder {
  CompareReportsController? _controller;

  CompareReportsController get controller => _controller!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Runs again when dependencies change. The controller is made only once.
    _controller ??= CompareReportsController(
      Navigator.of(context),
      findSession(),
      widget.comparison,
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    disposeOwnSession();
    super.dispose();
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _dismiss() => controller.dismiss(
    askReason: () => DismissReasonSheet.show(context),
    onError: _showError,
  );

  void _confirmLink() => controller.confirmLink(
    onError: _showError,
    confirm: () => ConfirmLinkSheet.show(
      context,
      thisReference: controller.comparison.thisReference,
      matchReference: controller.comparison.matchReference,
      incidentCase: controller.existingCase,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final ReportComparison comparison = controller.comparison;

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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PersonnelTopBar(
                  title: 'Compare Reports',
                  onBack: controller.goBack,
                  onHome: controller.goHome,
                ),
                CompareHeaderCard(comparison: comparison),
                const SizedBox(height: PersonnelSizes.space12),
                ReportPairTiles(
                  thisReference: comparison.thisReference,
                  matchReference: comparison.matchReference,
                ),
                const SizedBox(height: PersonnelSizes.space12),
                ComparisonTable(fields: comparison.fields),
                const SizedBox(height: PersonnelSizes.space16),
                if (!slot6IsLive) ...[
                  const DemoNote(
                    message: 'Demo only. Decisions are not saved.',
                  ),
                  const SizedBox(height: PersonnelSizes.space16),
                ],
                DecisionButtons(
                  first: ActionButton(label: 'Dismiss', onTap: _dismiss),
                  // Figma 6.3. Needs the match's existing case.
                  second: ActionButton(
                    label: 'Confirm link',
                    kind: ActionKind.primary,
                    onTap: controller.canConfirmLink ? _confirmLink : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
