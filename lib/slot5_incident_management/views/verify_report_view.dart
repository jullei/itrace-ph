import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_scaffold.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../controllers/verify_report_controller.dart';
import '../models/incident_report.dart';
import '../models/report_details.dart';
import '../models/verification_check.dart';
import 'widgets/action_error_banner.dart';
import 'widgets/checklist_row.dart';
import 'widgets/hifi_colors.dart';
import 'widgets/action_button.dart';
import 'widgets/bottom_action_bar.dart';
import 'widgets/shadow_card.dart';
import 'widgets/verify_confirm_sheet.dart';
import 'widgets/verify_success_sheet.dart';

/// Figma 5.5 / 5.6 Verify Incident.
///
/// With the Sample action source this is a demonstration that verifies
/// nothing. With the backend source, confirming saves the first screening.
class VerifyReportView extends StatefulWidget {
  const VerifyReportView({super.key, required this.details});

  final ReportDetails details;

  @override
  State<VerifyReportView> createState() => _VerifyReportViewState();
}

class _VerifyReportViewState extends State<VerifyReportView> {
  late final VerifyReportController _controller;

  @override
  void initState() {
    super.initState();
    _controller = VerifyReportController(Navigator.of(context), widget.details);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _verify() {
    final IncidentReport report = _controller.report;

    _controller.verify(
      confirm: () =>
          VerifyConfirmSheet.show(context, isLive: _controller.isLive),
      showSuccess: () async =>
          mounted &&
          await VerifySuccessSheet.show(
            context,
            report,
            isLive: _controller.isLive,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PersonnelScaffold(
      selectedTab: PersonnelTab.reports,
      // The highlighted Reports tab goes back to the list of reports.
      isSelectedTappable: true,
      onSelect: _controller.openTab,
      body: SafeArea(
        bottom: false,
        // Rebuilds when a check changes, so the button can turn on.
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => LayoutBuilder(
            builder: (context, constraints) {
              final bool isBarFixed = BottomActionBar.fits(
                context,
                actions: _actions,
                footerHeight: 24,
                width: constraints.maxWidth,
                height: constraints.maxHeight,
              );

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // The checklist scrolls on its own and ends above the bar.
                  Expanded(child: _buildContent(isBarFixed: isBarFixed)),
                  if (isBarFixed)
                    BottomActionBar(
                      semanticLabel: _actionsLabel,
                      actions: _actions,
                      footer: _helper,
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// Report summary and checklist. On short screens the button follows them.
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
              title: 'Verify Incident',
              onBack: _controller.goBack,
              onHome: _controller.goHome,
            ),
            if (_controller.isLoading)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: LinearProgressIndicator(),
              ),
            if (_controller.errorMessage != null)
              ActionErrorBanner(message: _controller.errorMessage!),
            _SummaryCard(report: _controller.report),
            const SizedBox(height: 12),
            const _InfoBanner(),
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(
                      'Verification checklist',
                      style: AppTextStyles.itemTitle.copyWith(
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${_controller.checkedCount} of '
                    '${VerificationCheck.values.length}',
                    style: AppTextStyles.meta.copyWith(
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '* All ${VerificationCheck.values.length} checks required',
                style: AppTextStyles.meta.copyWith(
                  color: AppColors.deepBurgundy,
                ),
              ),
            ),
            Column(
              spacing: 10,
              children: [
                for (final check in VerificationCheck.values)
                  ChecklistRow(
                    label: check.label,
                    isChecked: _controller.isChecked(check),
                    onTap: () => _controller.toggle(check),
                  ),
              ],
            ),
            if (!isBarFixed)
              BottomActionBar.inline(
                semanticLabel: _actionsLabel,
                actions: _actions,
                footer: _helper,
              ),
          ],
        ),
      ),
    );
  }

  /// Under the button: what is missing, or that the button is ready.
  Widget get _helper => Text(
    _controller.isComplete
        ? 'All checks complete'
        : 'Complete all ${VerificationCheck.values.length} checks to continue',
    textAlign: TextAlign.center,
    style: AppTextStyles.meta.copyWith(color: AppColors.textMuted),
  );

  /// Read by screen readers.
  static const String _actionsLabel = 'Verification';

  /// Grey and disabled until every check is done.
  List<ActionButton> get _actions => [
    ActionButton(
      label: _controller.isLoading ? 'Saving…' : 'Verify Incident',
      kind: ActionKind.primary,
      minHeight: 52,
      disabledTextColor: HifiColors.disabledText,
      onTap: _controller.isComplete && !_controller.isLoading ? _verify : null,
    ),
  ];
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.report});

  final IncidentReport report;

  @override
  Widget build(BuildContext context) {
    return ShadowCard(
      padding: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            report.title,
            style: AppTextStyles.itemTitle.copyWith(color: AppColors.textDark),
          ),
          Text(
            '${report.reference} · ${report.reporterName} · '
            '${report.fileCount} evidence files',
            style: AppTextStyles.meta.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

/// Says what the first screening is. Paper wording: the Admin does the
/// second screening (the hi-fi's "QA / HR" is not used).
class _InfoBanner extends StatelessWidget {
  const _InfoBanner();

  @override
  Widget build(BuildContext context) {
    final TextStyle style = AppTextStyles.meta.copyWith(
      color: HifiColors.infoText,
    );
    final TextStyle bold = style.copyWith(fontWeight: FontWeight.w700);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: HifiColors.infoBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Text.rich(
          TextSpan(
            style: style,
            children: [
              const TextSpan(text: "This is the officer's "),
              TextSpan(text: 'first screening', style: bold),
              const TextSpan(
                text:
                    ". After you confirm, the report goes to the Admin's "
                    'second screening before it becomes Verified.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
