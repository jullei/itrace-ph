import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/models/reporter_tab.dart';
import '../../shared/utils/page_opener.dart';
import '../../shared/utils/reporter_tabs.dart';
import '../models/notification_detail.dart';
import '../models/reporter_notification.dart';
import '../services/reporter_notification_source.dart';
import '../utils/tracking_dates.dart';
import 'tracking_controller.dart';

/// The Scam Alert and Announcement pages opened from a notification
/// (Figma "Scam Alert" and "Announcement").
///
/// A Scam Alert has a chip, title, posted date, text and a "What to do"
/// card, with Start a Report and Reporting Guide. An Announcement has a chip,
/// title, posted date and text, with Back to Notifications.
class NotificationDetailController extends TrackingController {
  NotificationDetailController(
    NavigatorState navigator,
    this.notificationId, {
    ReporterNotificationSource? source,
    DateTime Function()? clock,
  }) : _source = source ?? reporterNotificationSource,
       _pages = PageOpener(navigator),
       _tabs = ReporterTabs(navigator),
       super(navigator, clock: clock);

  final String notificationId;
  final ReporterNotificationSource _source;
  final PageOpener _pages;
  final ReporterTabs _tabs;

  static const String unableToLoadMessage =
      'Unable to load this notification. Check your connection and try again.';

  NotificationDetail? _detail;

  NotificationDetail? get detail => _detail;

  bool get hasLoadError =>
      _detail == null && errorMessage != null && !isSessionExpired;

  bool get isScamAlert => _detail?.kind == NotificationKind.scamAlert;

  /// The page title: "Scam Alert" or "Announcement".
  String get pageTitle => isScamAlert ? 'Scam Alert' : 'Announcement';

  /// The chip above the headline: "Scam Alert" or "System Announcement".
  String get chipLabel => isScamAlert ? 'Scam Alert' : 'System Announcement';

  String get title => _detail?.title ?? '';

  /// "Posted Dec 4, 2026"
  String get postedLabel => _detail == null
      ? ''
      : 'Posted ${TrackingDates.mediumDate(_detail!.postedAt)}';

  /// The text, one entry per paragraph.
  List<String> get paragraphs => (_detail?.body ?? '')
      .split(RegExp(r'\n\s*\n'))
      .map((p) => p.trim())
      .where((p) => p.isNotEmpty)
      .toList();

  /// The "What to do" bullets. The card is hidden when there are none.
  List<String> get steps => _detail?.steps ?? const [];

  /// Start a Report and Reporting Guide belong to a Scam Alert only.
  bool get showsReportActions => isScamAlert;

  Future<void> load() => runTracked(() async {
    _detail = await _source.loadDetail(notificationId);
  });

  Future<void> retry() => load();

  /// "Start a Report" opens the report form.
  Future<void> startReport() => _pages.open(AppRoutes.reportForm);

  /// "Reporting Guide".
  Future<void> openReportingGuide() => _pages.open(AppRoutes.reportingGuide);

  /// "Back to Notifications".
  void backToNotifications() => navigator.maybePop();

  void openTab(ReporterTab tab) => _tabs.open(tab);

  void goBack() => navigator.maybePop();
}
