import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/personnel_sizes.dart';
import '../../shared/constants/personnel_text_styles.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../controllers/related_incidents_controller.dart';
import '../controllers/related_links_scope.dart';
import '../controllers/related_links_session.dart';
import 'widgets/link_summary_card.dart';
import 'widgets/no_links_card.dart';
import 'widgets/suggestion_card.dart';

/// Figma 6.1 Related Incident Suggestions. Shows static sample data.
///
/// After every suggestion is dismissed it shows Figma's empty state.
class RelatedIncidentsView extends StatefulWidget {
  const RelatedIncidentsView({super.key});

  @override
  State<RelatedIncidentsView> createState() => _RelatedIncidentsViewState();
}

class _RelatedIncidentsViewState extends State<RelatedIncidentsView> {
  RelatedIncidentsController? _controller;

  /// Only set when there is no RelatedLinksScope above this screen, which
  /// happens in some tests. The app's shared session is never disposed here.
  RelatedLinksSession? _ownSession;

  RelatedIncidentsController get controller => _controller!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Runs again when dependencies change. The controller is made only once.
    if (_controller != null) return;

    final RelatedLinksSession session =
        RelatedLinksScope.maybeOf(context) ??
        (_ownSession = RelatedLinksSession());
    _controller = RelatedIncidentsController(Navigator.of(context), session);
  }

  @override
  void dispose() {
    _controller?.dispose();
    _ownSession?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: PersonnelBottomNav(
        selectedTab: PersonnelTab.related,
        onSelect: controller.openTab,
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
          child: PersonnelContentWidth(
            child: ListenableBuilder(
              listenable: controller,
              builder: (context, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // A tab page: Back already returns to the dashboard, so
                  // there is no Home icon.
                  PersonnelTopBar(
                    title: 'Related Incidents',
                    onBack: controller.goBack,
                  ),
                  LinkSummaryCard(
                    headline: controller.headline,
                    check: controller.check,
                  ),
                  const _SuggestionsHeading(),
                  _buildSuggestions(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSuggestions() {
    return controller.isEmpty ? const NoLinksCard() : _buildCards();
  }

  Widget _buildCards() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PersonnelSizes.listGap,
      children: [
        for (final suggestion in controller.visibleSuggestions)
          SuggestionCard(
            key: ValueKey(suggestion.reference),
            suggestion: suggestion,
            onCompare: () => controller.compare(suggestion),
          ),
      ],
    );
  }
}

/// "Suggested related reports" with "By confidence" on the right.
///
/// Unlike SectionHeading, "By confidence" moves below the title when there
/// is no room, so the title never breaks inside a word.
class _SuggestionsHeading extends StatelessWidget {
  const _SuggestionsHeading();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        top: PersonnelSizes.sectionTop,
        bottom: PersonnelSizes.sectionBottom,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: PersonnelSizes.space8,
        runSpacing: PersonnelSizes.space2,
        children: [
          Text(
            'Suggested related reports',
            style: PersonnelTextStyles.sectionHeading.copyWith(
              color: AppColors.textDark,
            ),
          ),
          Text(
            'By confidence',
            style: PersonnelTextStyles.meta.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
