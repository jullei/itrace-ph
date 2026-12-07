import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/personnel_sizes.dart';
import '../../shared/constants/personnel_text_styles.dart';
import '../../shared/models/report_status.dart';
import '../../shared/utils/app_exception.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../shared/widgets/personnel_content_width.dart';
import '../../shared/widgets/personnel_scaffold.dart';
import '../../shared/widgets/personnel_top_bar.dart';
import '../../shared/widgets/responsive_grid.dart';
import '../../slot5_incident_management/models/incident_report.dart';
import '../../slot5_incident_management/services/incident_report_source.dart';
import '../../slot5_incident_management/services/refreshable.dart';
import '../../slot5_incident_management/views/widgets/action_error_banner.dart';
import '../../slot5_incident_management/views/widgets/report_list_card.dart';
import '../controllers/related_incidents_controller.dart';
import 'related_links_session_holder.dart';
import 'widgets/link_summary_card.dart';
import 'widgets/no_links_card.dart';
import 'widgets/suggestion_card.dart';
import 'widgets/undo_banner.dart';

/// Figma 6.1 Related Incident Suggestions. Shows static sample data.
///
/// Right after a dismissal it shows Figma 6.5's banner with Undo. After
/// every suggestion is dismissed it shows Figma's empty state.
class RelatedIncidentsView extends StatefulWidget {
  const RelatedIncidentsView({super.key, this.hasReport = true});

  /// False when the tab is opened without a report (live data only): there
  /// is nothing to check, so the page says how to start.
  final bool hasReport;

  @override
  State<RelatedIncidentsView> createState() => _RelatedIncidentsViewState();
}

class _RelatedIncidentsViewState extends State<RelatedIncidentsView>
    with RelatedLinksSessionHolder {
  RelatedIncidentsController? _controller;

  /// The banner when it is inside the page, so it can be scrolled into view.
  final GlobalKey _inlineBannerKey = GlobalKey();

  /// The dismissal whose inline banner was last scrolled into view.
  String? _revealedFor;

  RelatedIncidentsController get controller => _controller!;

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _undo() => controller.undo(onError: _showError);

  /// The page may still be scrolled to where Compare was tapped, so an
  /// inline banner at the top would be out of sight. Scroll to it once.
  void _revealInlineBanner(String reference) {
    if (_revealedFor == reference) return;
    _revealedFor = reference;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final BuildContext? banner = _inlineBannerKey.currentContext;
      if (!mounted || banner == null) return;
      Scrollable.ensureVisible(
        banner,
        duration: const Duration(milliseconds: 200),
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Runs again when dependencies change. The controller is made only once.
    _controller ??= RelatedIncidentsController(
      Navigator.of(context),
      findSession(),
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
      selectedTab: PersonnelTab.related,
      onSelect: controller.openTab,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => LayoutBuilder(
            builder: (context, constraints) {
              final bool hasBanner = controller.recentlyDismissed != null;
              // As with BottomActionBar: fixed only while it leaves the page
              // at least half of the height.
              final double width = constraints.maxWidth.clamp(
                0,
                PersonnelContentWidth.maxWidthOf(context, wide: true) +
                    2 * AppConstants.personnelPadding,
              );
              final bool isBannerFixed =
                  hasBanner &&
                  UndoBanner.estimateHeight(
                            context,
                            width - 2 * AppConstants.personnelPadding,
                          ) +
                          PersonnelSizes.space12 <=
                      constraints.maxHeight / 2;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _buildPage(
                      inlineBanner: hasBanner && !isBannerFixed,
                    ),
                  ),
                  // Figma 6.5: above the navigation. The page ends above it,
                  // so nothing is hidden behind the banner.
                  if (isBannerFixed)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppConstants.personnelPadding,
                        0,
                        AppConstants.personnelPadding,
                        PersonnelSizes.space12,
                      ),
                      child: PersonnelContentWidth(
                        wide: true,
                        child: UndoBanner(onUndo: _undo),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// [inlineBanner]: with very large text the banner is too tall to stay
  /// fixed, so it goes at the top of the page instead.
  Widget _buildPage({required bool inlineBanner}) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppConstants.personnelPadding,
        PersonnelContentWidth.topPaddingOf(context, phone: 8),
        AppConstants.personnelPadding,
        16,
      ),
      child: PersonnelContentWidth(
        wide: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // A tab page: Back already returns to the dashboard, so there is
            // no Home icon.
            PersonnelTopBar(
              title: 'Related Incidents',
              onBack: controller.goBack,
            ),
            if (inlineBanner) ...[
              Builder(
                builder: (context) {
                  _revealInlineBanner(controller.recentlyDismissed!);
                  return UndoBanner(key: _inlineBannerKey, onUndo: _undo);
                },
              ),
              const SizedBox(height: PersonnelSizes.space12),
            ],
            if (!widget.hasReport) ...[
              Padding(
                padding: const EdgeInsets.all(PersonnelSizes.space16),
                child: Text(
                  'Open a report and tap Related Incidents to see reports '
                  'that may be linked to it.',
                  textAlign: TextAlign.center,
                  style: PersonnelTextStyles.meta.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              // The officer's reports, so the tab is not empty: each opens
              // its Related Incidents.
              _ReportPicker(
                onPick: (report) => controller.checkReport(report.reference),
              ),
            ] else ...[
              LinkSummaryCard(
                headline: controller.headline,
                check: controller.check,
              ),
              const _SuggestionsHeading(),
              _buildSuggestions(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestions() {
    return controller.isEmpty ? const NoLinksCard() : _buildCards();
  }

  Widget _buildCards() {
    return ResponsiveGrid(
      spacing: PersonnelSizes.listGap,
      minItemWidth: 360,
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

/// The officer's reports on the Related tab opened without a report. Each
/// card opens Related Incidents for that report.
class _ReportPicker extends StatefulWidget {
  const _ReportPicker({required this.onPick});

  final ValueChanged<IncidentReport> onPick;

  @override
  State<_ReportPicker> createState() => _ReportPickerState();
}

class _ReportPickerState extends State<_ReportPicker> {
  bool _isLoading = incidentReportSource is Refreshable;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (_isLoading) _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    String? error;
    try {
      await refreshSource(incidentReportSource);
    } on AppException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Something went wrong. Please try again.';
    }
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.all(PersonnelSizes.space24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final String? error = _error;
    if (error != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ActionErrorBanner(message: error),
          TextButton(onPressed: _load, child: const Text('Try again')),
        ],
      );
    }
    // A rejected report is closed, so it has nothing left to link.
    final List<IncidentReport> reports = incidentReportSource.reports
        .where((report) => report.status != ReportStatus.rejected)
        .toList();
    return ResponsiveGrid(
      spacing: PersonnelSizes.listGap,
      minItemWidth: 360,
      children: [
        for (final IncidentReport report in reports)
          ReportListCard(
            key: ValueKey(report.reference),
            report: report,
            actionLabel: 'Related Incidents',
            onTap: () => widget.onPick(report),
          ),
      ],
    );
  }
}
