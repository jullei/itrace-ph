import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/personnel_sizes.dart';
import '../../shared/constants/personnel_text_styles.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_scaffold.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../../shared/widgets/section_heading.dart';
import '../controllers/case_details_controller.dart';
import '../models/incident_case.dart';
import 'related_links_session_holder.dart';
import 'widgets/activity_card.dart';
import 'widgets/case_stat_tiles.dart';
import 'widgets/case_summary_card.dart';
import 'widgets/case_updated_banner.dart';
import 'widgets/grouped_reports_card.dart';
import 'widgets/shared_identifiers_card.dart';

/// Figma 6.6 Case Details: a case with the reports linked into it.
///
/// Shows static sample data plus this session's links. Nothing is saved.
class CaseDetailsView extends StatefulWidget {
  const CaseDetailsView({super.key, required this.incidentCase});

  /// The case before anything was linked.
  final IncidentCase incidentCase;

  @override
  State<CaseDetailsView> createState() => _CaseDetailsViewState();
}

class _CaseDetailsViewState extends State<CaseDetailsView>
    with RelatedLinksSessionHolder {
  CaseDetailsController? _controller;

  CaseDetailsController get controller => _controller!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Runs again when dependencies change. The controller is made only once.
    _controller ??= CaseDetailsController(
      Navigator.of(context),
      findSession(),
      widget.incidentCase,
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    disposeOwnSession();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PersonnelScaffold(
      selectedTab: PersonnelTab.records,
      onSelect: controller.openTab,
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
            child: ListenableBuilder(
              listenable: controller,
              builder: (context, _) {
                final IncidentCase incidentCase = controller.incidentCase;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PersonnelTopBar(
                      title: 'Case Details',
                      onBack: controller.goBack,
                      onHome: controller.goHome,
                    ),
                    if (controller.hasUpdate) ...[
                      CaseUpdatedBanner(title: controller.updateTitle),
                      const SizedBox(height: PersonnelSizes.space12),
                    ],
                    CaseSummaryCard(incidentCase: incidentCase),
                    const SizedBox(height: PersonnelSizes.space12),
                    CaseStatTiles(incidentCase: incidentCase),
                    _GroupedReportsHeading(onAdd: controller.addReport),
                    GroupedReportsCard(
                      reports: incidentCase.reports,
                      newlyLinked: controller.newlyLinked,
                      onOpen: controller.openReport,
                    ),
                    const SizedBox(height: PersonnelSizes.space12),
                    SharedIdentifiersCard(
                      identifiers: incidentCase.sharedIdentifiers,
                      reportCount: incidentCase.reportCount,
                    ),
                    const SizedBox(height: PersonnelSizes.space12),
                    ActivityCard(entries: controller.activity),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// "Grouped reports" with "+ Add report" on the right.
///
/// The link moves below the title when there is no room, so the title
/// never breaks inside a word.
class _GroupedReportsHeading extends StatelessWidget {
  const _GroupedReportsHeading({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    // The link's 44 px tap area already adds about 12 px above and below
    // the text, so less padding is needed than for SectionHeading.
    return Padding(
      padding: const EdgeInsets.only(top: PersonnelSizes.space4),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: PersonnelSizes.space8,
        children: [
          Text(
            'Grouped reports',
            style: PersonnelTextStyles.sectionHeading.copyWith(
              color: AppColors.textDark,
            ),
          ),
          SectionLink(label: '+ Add report', onTap: onAdd),
        ],
      ),
    );
  }
}
