import 'package:flutter/material.dart';
import '../controllers/my_reports_controller.dart';
import '../models/report_list_filter.dart';
import '../../shared/models/reporter_tab.dart';
import 'tracking_view_widgets.dart';

class MyReportsView extends StatefulWidget {
  const MyReportsView({super.key, this.clock});
  final DateTime Function()? clock;
  @override
  State<MyReportsView> createState() => _MyReportsViewState();
}

class _MyReportsViewState extends State<MyReportsView> {
  late final MyReportsController c;
  @override
  void initState() {
    super.initState();
    c = MyReportsController(Navigator.of(context), clock: widget.clock);
    WidgetsBinding.instance.addPostFrameCallback((_) => c.load());
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: c,
    builder: (context, _) => TrackingPage(
      title: 'My Reports',
      subtitle: c.subtitle,
      onBack: c.goBack,
      action: TextButton(
        onPressed: c.startReport,
        child: const Text('+ New Report'),
      ),
      bottomNavigationBar: ReporterBottomNav(
        selected: 'myReports',
        onSelect: c.openTab,
      ),
      child: _body(),
    ),
  );
  Widget _body() {
    if (c.viewState == MyReportsViewState.loading)
      return const TrackingStatePanel(
        title: 'Loading reports',
        message: 'Please wait...',
      );
    if (c.viewState == MyReportsViewState.sessionExpired)
      return TrackingStatePanel(
        title: 'Session expired',
        message: 'Please log in again to view your reports.',
        buttonLabel: 'Log in again',
        onPressed: c.logInAgain,
      );
    if (c.viewState == MyReportsViewState.error)
      return TrackingStatePanel(
        title: 'Unable to load your reports',
        message: c.listErrorMessage ?? MyReportsController.unableToLoadMessage,
        buttonLabel: 'Retry',
        onPressed: c.retry,
      );
    return RefreshIndicator(
      onRefresh: c.refresh,
      child: TrackingBody(
        children: [
          if (c.showFilters)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final f in ReportListFilter.values)
                  ChoiceChip(
                    label: Text(f.label),
                    selected: c.filter == f,
                    onSelected: (_) => c.selectFilter(f),
                  ),
              ],
            ),
          if (c.showDrafts) ...[
            const SizedBox(height: 18),
            const Text(
              'Drafts',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            for (final d in c.drafts)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.edit_note),
                  title: Text((d as dynamic).title ?? 'Untitled draft'),
                  subtitle: Text(c.savedLabel(d)),
                  onTap: () => c.openDraft(d),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Delete this draft?'),
                          content: const Text(
                            'This draft will be permanently removed.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Delete'),
                            ),
                          ],
                        ),
                      );
                      if (ok == true) c.deleteDraft(d);
                    },
                  ),
                ),
              ),
          ],
          if (c.viewState == MyReportsViewState.empty)
            TrackingStatePanel(
              title: 'No Reports Yet',
              message: 'You have not submitted a report yet.',
              buttonLabel: 'Start a Report',
              onPressed: c.startReport,
            ),
          if (c.viewState == MyReportsViewState.filterEmpty)
            TrackingStatePanel(
              title: 'No reports with this status',
              message: 'Try viewing all reports.',
              buttonLabel: 'Show All',
              onPressed: c.showAll,
            ),
          if (c.viewState == MyReportsViewState.draftsOnly)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('You have not submitted any reports yet.'),
            ),
          for (final r in c.reports)
            Card(
              margin: const EdgeInsets.only(top: 10),
              child: ListTile(
                title: Text((r as dynamic).title),
                subtitle: Text(
                  c.metaLine(r) +
                      ((r as dynamic).status?.label == null
                          ? ''
                          : '\n${(r as dynamic).status.label}'),
                ),
                isThreeLine: true,
                trailing: const Icon(Icons.chevron_right),
                onTap: () => c.openReport(r),
              ),
            ),
          if (c.loadMoreFailed)
            TextButton(
              onPressed: c.loadMore,
              child: const Text('Unable to load more reports. Retry'),
            ),
          if (c.hasMore)
            Center(
              child: TextButton(
                onPressed: c.loadMore,
                child: c.isLoadingMore
                    ? const CircularProgressIndicator()
                    : const Text('Load more'),
              ),
            ),
        ],
      ),
    );
  }
}
