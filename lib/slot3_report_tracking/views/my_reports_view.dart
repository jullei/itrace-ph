import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_type.dart';
import '../../shared/models/report_status.dart';
import '../../shared/models/reporter_tab.dart';
import '../../shared/widgets/status_pill.dart';
import '../controllers/my_reports_controller.dart';
import '../models/draft_report.dart';
import '../models/report_list_filter.dart';
import '../models/tracked_report.dart';
import 'tracking_view_widgets.dart';

class MyReportsView extends StatefulWidget {
  const MyReportsView({super.key, this.clock});
  final DateTime Function()? clock;
  @override
  State<MyReportsView> createState() => _MyReportsViewState();
}

class _MyReportsViewState extends State<MyReportsView> {
  late final MyReportsController c;
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    c = MyReportsController(Navigator.of(context), clock: widget.clock);
    c.addListener(_showToastIfAny);
    _scroll.addListener(_loadMoreNearEnd);
    WidgetsBinding.instance.addPostFrameCallback((_) => c.load());
  }

  @override
  void dispose() {
    c.removeListener(_showToastIfAny);
    _scroll.dispose();
    c.dispose();
    super.dispose();
  }

  /// "Report removed from your reports." after a withdrawal.
  void _showToastIfAny() {
    final String? message = c.toast;
    if (message == null || !mounted) return;
    c.clearToast();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    });
  }

  void _loadMoreNearEnd() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.extentAfter < 240) c.loadMore();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: c,
    builder: (context, _) {
      final MyReportsViewState state = c.viewState;
      // Empty and signed-out states use the small centered title.
      final bool compact =
          state == MyReportsViewState.empty ||
          state == MyReportsViewState.draftsOnly ||
          state == MyReportsViewState.sessionExpired;
      return TrackingPage(
        title: 'My Reports',
        subtitle: state == MyReportsViewState.sessionExpired
            ? null
            : c.subtitle,
        header: compact ? TrackingHeader.centered : TrackingHeader.large,
        showBack: false,
        navSelected: ReporterTab.myReports,
        onNavSelect: c.openTab,
        child: _body(state),
      );
    },
  );

  Widget _body(MyReportsViewState state) {
    switch (state) {
      case MyReportsViewState.loading:
        return const _ReportsSkeleton();
      case MyReportsViewState.sessionExpired:
        return TrackingStatePanel.sessionExpired(onLogIn: c.logInAgain);
      case MyReportsViewState.empty:
        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: const BoxDecoration(
                    color: AppColors.paleBlush,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.description_outlined,
                    size: 40,
                    color: AppColors.burgundy,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'No Reports Yet',
                  style: AppType.bodyStrong.copyWith(
                    fontSize: 20,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'You have not submitted any reports yet.',
                  textAlign: TextAlign.center,
                  style: AppType.small.copyWith(color: AppColors.textMuted),
                ),
                const SizedBox(height: 28),
                TrackingButton(label: 'Start a Report', onPressed: c.startReport),
                const SizedBox(height: 16),
                Text(
                  'Not sure where to begin?',
                  style: AppType.small.copyWith(color: AppColors.textDark),
                ),
                InkWell(
                  onTap: c.readGuide,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      'Read the Reporting Guide',
                      style: AppType.small.copyWith(
                        color: AppColors.burgundy,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                        decorationColor: AppColors.burgundy,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      case MyReportsViewState.error:
        return Column(
          children: [
            _filters(),
            Expanded(
              child: TrackingStatePanel.loadError(
                message:
                    c.listErrorMessage ?? MyReportsController.unableToLoadMessage,
                onRetry: c.retry,
              ),
            ),
          ],
        );
      case MyReportsViewState.filterEmpty:
      case MyReportsViewState.draftsOnly:
      case MyReportsViewState.content:
        return _list(state);
    }
  }

  // ---- Filters -------------------------------------------------------------

  Widget _filters() => SizedBox(
    height: 56,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      itemCount: ReportListFilter.values.length,
      separatorBuilder: (context, index) => const SizedBox(width: 8),
      itemBuilder: (_, i) {
        final ReportListFilter f = ReportListFilter.values[i];
        return TrackingFilterChip(
          label: f.label,
          selected: c.filter == f,
          onTap: () => c.selectFilter(f),
        );
      },
    ),
  );

  // ---- List ----------------------------------------------------------------

  Widget _list(MyReportsViewState state) {
    final bool showFab =
        state == MyReportsViewState.content &&
        c.filter == ReportListFilter.all;
    return Column(
      children: [
        // The drafts-only screen has no filter row.
        if (state != MyReportsViewState.draftsOnly) _filters(),
        Expanded(
          child: Stack(
            children: [
              RefreshIndicator(
                onRefresh: c.refresh,
                child: ListView(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(20, 4, 20, showFab ? 96 : 24),
                  children: [
                    if (c.showDrafts) ...[
                      _sectionTitle('Drafts'),
                      TrackingResponsiveColumns(
                        spacing: 10,
                        children: [
                          for (final DraftReport d in c.drafts) _draftCard(d),
                        ],
                      ),
                      if (c.reports.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _sectionTitle('Reports'),
                      ],
                    ],
                    if (state == MyReportsViewState.filterEmpty)
                      SizedBox(
                        height: 360,
                        child: TrackingStatePanel(
                          message: 'No reports with this status.',
                          buttonLabel: 'Show All',
                          buttonOutlined: true,
                          onPressed: c.showAll,
                        ),
                      ),
                    if (state == MyReportsViewState.draftsOnly)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Text(
                          'You have not submitted any reports yet.',
                          textAlign: TextAlign.center,
                          style: AppType.small.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    if (c.reports.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: TrackingResponsiveColumns(
                          spacing: 10,
                          children: [
                            for (final TrackedReport r in c.reports)
                              _reportCard(r),
                          ],
                        ),
                      ),
                    if (c.loadMoreFailed)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: TrackingBanner(
                          message: MyReportsController.unableToLoadMoreMessage,
                          onRetry: c.loadMore,
                        ),
                      ),
                    if (c.isLoadingMore)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                  ],
                ),
              ),
              if (showFab)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 16,
                  child: Center(child: _NewReportButton(onTap: c.startReport)),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 6),
    child: Text(
      text,
      style: AppType.bodyStrong.copyWith(color: AppColors.textDark),
    ),
  );

  Widget _draftCard(DraftReport d) => TrackingTapCard(
      onTap: () => c.openDraft(d),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (d.category.isNotEmpty) ...[
                  TrackingTag(d.category),
                  const SizedBox(height: 8),
                ],
                Text(
                  d.title,
                  style: AppType.bodyStrong.copyWith(
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  c.savedLabel(d),
                  style: AppType.caption.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Delete draft',
            onPressed: () => _confirmDelete(d),
            icon: const Icon(
              Icons.delete_outline,
              color: AppColors.stoneGrey,
              size: 22,
            ),
          ),
        ],
      ),
  );

  Widget _reportCard(TrackedReport r) {
    final String? files = c.filesLabel(r);
    final String? deadline = c.deadlineLabel(r);
    final bool needsAction = r.status == ReportStatus.needsMoreInformation;
    return TrackingTapCard(
        onTap: () => c.openReport(r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (r.category.isNotEmpty) TrackingTag(r.category),
                StatusPill(status: r.status),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              r.title,
              style: AppType.bodyStrong.copyWith(color: AppColors.textDark),
            ),
            const SizedBox(height: 2),
            Text(
              c.metaLine(r),
              style: AppType.caption.copyWith(color: AppColors.textMuted),
            ),
            if (needsAction) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.paleBlush,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Action needed: add more information',
                  style: AppType.small.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.deepBurgundy,
                  ),
                ),
              ),
            ],
            if (files != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.attach_file,
                    size: 14,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 2),
                  Text(
                    files,
                    style: AppType.caption.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ],
            if (needsAction && deadline != null) ...[
              const SizedBox(height: 4),
              Text(
                deadline,
                style: AppType.captionStrong.copyWith(
                  color: AppColors.deepBurgundy,
                ),
              ),
            ],
          ],
        ),
    );
  }

  /// "Delete this draft?" bottom sheet.
  Future<void> _confirmDelete(DraftReport draft) async {
    final bool? confirmed = await showTrackingSheet<bool>(
      context,
      (ctx) => TrackingSheetBody(
        title: 'Delete this draft?',
        message: 'This draft will be permanently deleted.',
        children: [
          TrackingButton(
            label: 'Delete Draft',
            destructive: true,
            onPressed: () => Navigator.pop(ctx, true),
          ),
          TrackingButton(
            label: 'Cancel',
            outlined: true,
            onPressed: () => Navigator.pop(ctx, false),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final bool deleted = await c.deleteDraft(draft);
    if (!deleted && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to delete this draft. Check your connection and try again.',
          ),
        ),
      );
    }
  }
}

/// Floating "+ New Report" pill above the bottom navigation.
class _NewReportButton extends StatelessWidget {
  const _NewReportButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.burgundy,
    elevation: 3,
    shadowColor: const Color(0x40000000),
    shape: const StadiumBorder(),
    child: InkWell(
      customBorder: const StadiumBorder(),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        child: Text(
          '+ New Report',
          style: AppType.button.copyWith(color: AppColors.pureWhite),
        ),
      ),
    ),
  );
}

class _ReportsSkeleton extends StatelessWidget {
  const _ReportsSkeleton();

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
    children: const [
      Row(
        children: [
          TrackingSkeleton(width: 64, height: 36, radius: 18),
          SizedBox(width: 8),
          TrackingSkeleton(width: 96, height: 36, radius: 18),
          SizedBox(width: 8),
          TrackingSkeleton(width: 110, height: 36, radius: 18),
        ],
      ),
      SizedBox(height: 20),
      TrackingSkeletonCard(),
      SizedBox(height: 12),
      TrackingSkeletonCard(),
      SizedBox(height: 12),
      TrackingSkeletonCard(),
    ],
  );
}
