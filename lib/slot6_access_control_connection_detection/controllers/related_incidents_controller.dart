import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/app_exception.dart';
import '../../shared/utils/page_opener.dart';
import '../../shared/utils/personnel_tabs.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../models/link_check.dart';
import '../models/related_suggestion.dart';
import '../services/related_incidents_source.dart';
import 'related_links_session.dart';

/// Handles Figma 6.1 Related Incident Suggestions and its 6.5 state.
///
/// It shows static sample suggestions until the backend exists. Dismissed
/// suggestions come from [session], which is never saved.
///
/// NOT PROTECTED: real authentication must guard this page before release.
class RelatedIncidentsController extends ChangeNotifier {
  RelatedIncidentsController(
    NavigatorState navigator,
    this._session, {
    RelatedIncidentsSource? source,
  }) : _navigator = navigator,
       _source = source ?? relatedIncidentsSource,
       _pages = PageOpener(navigator),
       _tabs = PersonnelTabs(navigator) {
    _session.addListener(notifyListeners);
  }

  /// How long the 6.5 banner stays. Not specified in Figma.
  static const Duration bannerDuration = Duration(seconds: 5);

  final NavigatorState _navigator;
  final PageOpener _pages;
  final PersonnelTabs _tabs;

  /// Shared with other screens. This controller does not own it.
  final RelatedLinksSession _session;

  String? _recentlyDismissed;
  Timer? _bannerTimer;
  bool _isDisposed = false;

  final RelatedIncidentsSource _source;

  LinkCheck get check => _source.check;

  /// Suggestions not dismissed or linked, most likely first.
  List<RelatedSuggestion> get visibleSuggestions =>
      _source.suggestions
          .where(
            (suggestion) =>
                !_session.isDismissed(suggestion.reference) &&
                !_session.isLinked(suggestion.reference),
          )
          .toList()
        ..sort((a, b) => a.confidence.index.compareTo(b.confidence.index));

  bool get isEmpty => visibleSuggestions.isEmpty;

  /// Figma 6.1 says "found"; after a dismissal, 6.5 says "left".
  String get headline {
    final int count = visibleSuggestions.length;
    final bool hasDismissed = count < _source.suggestions.length;
    final String links = count == 1 ? 'possible link' : 'possible links';
    return '$count $links ${hasDismissed ? 'left' : 'found'}';
  }

  /// The suggestion just dismissed, while the 6.5 banner offers Undo.
  String? get recentlyDismissed => _recentlyDismissed;

  void goBack() => _navigator.maybePop();

  void openTab(PersonnelTab tab) => _tabs.open(tab);

  /// From the tab opened without a report: Related Incidents for the report
  /// with [reference].
  Future<void> checkReport(String reference) =>
      _pages.open(AppRoutes.relatedIncidents, arguments: reference);

  /// Opens the comparison. Only ITP-2026-0098 has comparison data in Figma;
  /// the router shows a placeholder for the others.
  ///
  /// The page closes with the reference only after a confirmed dismissal.
  /// Back or Cancel return nothing, so no banner is shown.
  Future<void> compare(RelatedSuggestion suggestion) async {
    final Object? result = await _pages.openForResult(
      AppRoutes.compareReports,
      arguments: suggestion.reference,
    );
    if (_isDisposed) return;
    if (result == suggestion.reference &&
        _session.isDismissed(suggestion.reference)) {
      _showBanner(suggestion.reference);
    }
  }

  /// Brings the dismissed suggestion back and hides the banner. With live
  /// data the dismissal is taken back on the server first; if that fails the
  /// suggestion stays dismissed and [onError] gets the message.
  Future<void> undo({void Function(String message)? onError}) async {
    final String? reference = _recentlyDismissed;
    if (reference == null) return;
    try {
      await _source.undo(reference);
    } on AppException catch (e) {
      if (!_isDisposed) onError?.call(e.message);
      return;
    }
    if (_isDisposed) return;
    _hideBanner();
    _session.restore(reference);
  }

  void _showBanner(String reference) {
    _bannerTimer?.cancel();
    _recentlyDismissed = reference;
    _bannerTimer = Timer(bannerDuration, _hideBanner);
    notifyListeners();
  }

  void _hideBanner() {
    _bannerTimer?.cancel();
    _bannerTimer = null;
    if (_recentlyDismissed == null) return;
    _recentlyDismissed = null;
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _bannerTimer?.cancel();
    _session.removeListener(notifyListeners);
    super.dispose();
  }
}
