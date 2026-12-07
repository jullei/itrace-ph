import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/base_controller.dart';
import '../../shared/utils/page_opener.dart';
import '../../shared/utils/personnel_tabs.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../../slot6_access_control_connection_detection/services/report_access_source.dart';
import '../models/personnel_notification.dart';
import '../services/incident_report_source.dart';
import '../services/notification_source.dart';

/// Handles Figma 5.11 Personnel Notifications.
///
/// With the Sample source, read marks live on this screen only and nothing
/// is saved. With a backend source (NotificationReadMarker), "Mark all read"
/// calls the server first and marks them read only after it succeeded;
/// opening one notification still marks it on this screen only.
///
/// NOT PROTECTED: real authentication must guard this page before release.
class PersonnelNotificationsController extends BaseController {
  PersonnelNotificationsController(
    NavigatorState navigator, {
    NotificationSource source = notificationSource,
    this._reports = incidentReportSource,
    ReportAccessSource? reportAccess,
    DateTime Function()? clock,
  }) : _navigator = navigator,
       _pages = PageOpener(navigator),
       _tabs = PersonnelTabs(navigator),
       _clock = clock ?? DateTime.now,
       _reportAccess = reportAccess ?? reportAccessSource,
       _source = source,
       notifications = source.notifications;

  final NavigatorState _navigator;
  final NotificationSource _source;
  final PageOpener _pages;
  final PersonnelTabs _tabs;
  final IncidentReportSource _reports;
  final ReportAccessSource _reportAccess;
  final DateTime Function() _clock;

  /// Newest first, as they were when the screen opened.
  final List<PersonnelNotification> notifications;

  /// Read on this screen. Forgotten when it closes.
  final Set<String> _readIds = {};

  bool isUnread(PersonnelNotification notification) =>
      notification.isUnread && !_readIds.contains(notification.id);

  int get unreadCount => notifications.where(isUnread).length;

  /// For example "1 unread", or "No unread" when all are read.
  String get unreadLabel =>
      unreadCount == 0 ? 'No unread' : '$unreadCount unread';

  /// True when "Mark all read" really reaches the backend.
  bool get savesReadMarks => _source is NotificationReadMarker;

  /// Marks every notification read. With a backend source it waits for the
  /// server, shows loading and any error, and marks nothing if it failed.
  Future<void> markAllRead() async {
    if (unreadCount == 0) return;
    final Object source = _source;
    if (source is NotificationReadMarker) {
      final bool saved = await runAction(source.markAllRead);
      if (!saved) return;
    }
    _readIds.addAll(notifications.map((n) => n.id));
    notifyListeners();
  }

  /// "12m ago", "1h ago", "3d ago", or "Just now".
  String timeLabel(PersonnelNotification notification) {
    final Duration age = _clock().difference(notification.receivedAt);
    if (age.inMinutes < 1) return 'Just now';
    if (age.inHours < 1) return '${age.inMinutes}m ago';
    if (age.inDays < 1) return '${age.inHours}h ago';
    return '${age.inDays}d ago';
  }

  /// Whether the notification's screen exists in this app with content.
  bool canOpen(PersonnelNotification notification) =>
      switch (notification.kind) {
        NotificationKind.newReport =>
          _reports.findDetails(notification.reportReference) != null,
        NotificationKind.relatedIncidents => true,
        // Live, the server decides when the report is opened.
        NotificationKind.evidenceOpened =>
          _reportAccess is HttpReportAccessSource
              ? notification.reportReference.isNotEmpty
              : _reportAccess.find(notification.reportReference) != null,
      };

  /// Opens the notification's screen and marks it read on this screen.
  /// Does nothing for notifications that [canOpen] rejects.
  Future<void> open(PersonnelNotification notification) async {
    if (!canOpen(notification)) return;
    if (_readIds.add(notification.id)) notifyListeners();
    await switch (notification.kind) {
      NotificationKind.newReport => _pages.open(
        AppRoutes.reportDetail,
        arguments: notification.reportReference,
      ),
      NotificationKind.relatedIncidents => _pages.open(
        AppRoutes.relatedIncidents,
      ),
      NotificationKind.evidenceOpened => _pages.open(
        AppRoutes.reportAccess,
        arguments: notification.reportReference,
      ),
    };
  }

  void goBack() => _navigator.maybePop();

  /// The highlighted Home tab returns to the one dashboard, like the others.
  void openTab(PersonnelTab tab) => _tabs.open(tab);
}
