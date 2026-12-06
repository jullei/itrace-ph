import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/models/reporter_tab.dart';
import '../../shared/utils/page_opener.dart';
import '../../shared/utils/reporter_tabs.dart';
import '../models/reporter_notification.dart';
import '../services/reporter_notification_source.dart';
import 'tracking_controller.dart';

/// The Reporting User's Notifications list (Final Paper 2.3.3.3).
///
/// Every event creates a notification, whether or not push or email is on.
/// Status notifications open the Status Timeline of their report; scam
/// alerts and announcements open their own page; safety advisories and tips
/// are read in the list.
class ReporterNotificationsController extends TrackingController {
  ReporterNotificationsController(
    NavigatorState navigator, {
    ReporterNotificationSource? source,
    DateTime Function()? clock,
  }) : _source = source ?? reporterNotificationSource,
       _pages = PageOpener(navigator),
       _tabs = ReporterTabs(navigator),
       super(navigator, clock: clock);

  final ReporterNotificationSource _source;
  final PageOpener _pages;
  final ReporterTabs _tabs;

  static const String unableToLoadMessage =
      'Unable to load your notifications. Check your connection and try again.';
  static const String unableToMarkReadMessage =
      'Unable to mark notifications as read. Try again.';
  static const String emptyMessage = 'You have no notifications yet.';

  List<ReporterNotification> _items = const [];
  bool _hasLoaded = false;

  /// Newest first.
  List<ReporterNotification> get notifications => _items;

  bool get hasLoaded => _hasLoaded;

  /// Loading failed: show [unableToLoadMessage] with Retry.
  bool get hasLoadError =>
      !_hasLoaded && errorMessage != null && !isSessionExpired;

  /// "You have no notifications yet."
  bool get isEmpty => _hasLoaded && _items.isEmpty;

  /// "Mark all read" failed; the notifications stay as they were.
  bool get markReadFailed => _hasLoaded && !isLoading && errorMessage != null;

  int get unreadCount => _items.where((n) => !n.isRead).length;

  /// "3 unread" under the title, or null when everything is read.
  String? get unreadLabel => unreadCount == 0 ? null : '$unreadCount unread';

  /// Mark all read is offered only while something is unread.
  bool get canMarkAllRead => unreadCount > 0 && !isLoading;

  /// The number on the dashboard's bell: "" for none, "99+" above 99.
  static String bellLabel(int unread) {
    if (unread <= 0) return '';
    return unread > 99 ? '99+' : '$unread';
  }

  Future<void> load() => runTracked(() async {
    final List<ReporterNotification> loaded = await _source.load();
    _items = [...loaded]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _hasLoaded = true;
  });

  Future<void> retry() => load();

  /// "Mark all read". Only the read state changes: nothing is deleted and no
  /// report changes. The list updates after the server accepted it.
  Future<void> markAllRead() async {
    if (!canMarkAllRead) return;
    await runTracked(() async {
      await _source.markAllRead();
      _items = [
        for (final n in _items) n.isRead ? n : n.copyWith(isRead: true),
      ];
    });
  }

  /// "now", "12m ago", "1h ago", "3d ago".
  String timeLabel(ReporterNotification notification) {
    final Duration age = now.difference(notification.createdAt);
    if (age.inMinutes < 1) return 'now';
    if (age.inHours < 1) return '${age.inMinutes}m ago';
    if (age.inDays < 1) return '${age.inHours}h ago';
    return '${age.inDays}d ago';
  }

  /// Whether selecting the notification opens anything.
  bool canOpen(ReporterNotification notification) {
    if (notification.kind.isAboutReport) return notification.reportId != null;
    return notification.kind.hasDetailPage;
  }

  /// Marks the notification read and opens what it refers to. A
  /// notification that opens nothing is still marked read.
  Future<void> open(ReporterNotification notification) async {
    if (!notification.isRead) {
      _items = [
        for (final n in _items)
          n.id == notification.id ? n.copyWith(isRead: true) : n,
      ];
      notifyIfAlive();
      unawaited(_markRead(notification.id));
    }
    if (!canOpen(notification)) return;

    if (notification.kind.isAboutReport) {
      await _pages.open(
        AppRoutes.reportTimeline,
        arguments: notification.reportId,
      );
    } else {
      await _pages.open(
        AppRoutes.notificationDetail,
        arguments: notification.id,
      );
    }
  }

  Future<void> _markRead(String id) async {
    try {
      await _source.markRead(id);
    } catch (error) {
      // Opening still works. A session that ended is shown on the next call.
      noteFailure(error);
      notifyIfAlive();
    }
  }

  void openTab(ReporterTab tab) => _tabs.open(tab);

  /// Back returns to the dashboard.
  void goBack() => navigator.maybePop();
}
