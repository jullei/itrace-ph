import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/page_opener.dart';
import '../../shared/utils/personnel_tabs.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../models/link_check.dart';
import '../models/related_suggestion.dart';
import '../models/sample_related_incidents.dart';
import 'related_links_session.dart';

/// Handles Figma 6.1 Related Incident Suggestions.
///
/// It shows static sample suggestions until the backend exists. Dismissed
/// suggestions come from [session], which is never saved.
///
/// NOT PROTECTED: real authentication must guard this page before release.
class RelatedIncidentsController extends ChangeNotifier {
  RelatedIncidentsController(NavigatorState navigator, this._session)
    : _navigator = navigator,
      _pages = PageOpener(navigator),
      _tabs = PersonnelTabs(navigator) {
    _session.addListener(notifyListeners);
  }

  final NavigatorState _navigator;
  final PageOpener _pages;
  final PersonnelTabs _tabs;

  /// Shared with other screens. This controller does not own it.
  final RelatedLinksSession _session;

  LinkCheck get check => sampleLinkCheck;

  /// Suggestions not dismissed, most likely first.
  List<RelatedSuggestion> get visibleSuggestions =>
      sampleRelatedSuggestions
          .where((suggestion) => !_session.isDismissed(suggestion.reference))
          .toList()
        ..sort((a, b) => a.confidence.index.compareTo(b.confidence.index));

  bool get isEmpty => visibleSuggestions.isEmpty;

  /// Figma 6.1 says "found"; after a dismissal, 6.5 says "left".
  String get headline {
    final int count = visibleSuggestions.length;
    final bool hasDismissed = count < sampleRelatedSuggestions.length;
    final String links = count == 1 ? 'possible link' : 'possible links';
    return '$count $links ${hasDismissed ? 'left' : 'found'}';
  }

  void goBack() => _navigator.maybePop();

  void openTab(PersonnelTab tab) => _tabs.open(tab);

  /// Only ITP-2026-0098 has comparison data in Figma. The router shows a
  /// placeholder for the others.
  Future<void> compare(RelatedSuggestion suggestion) =>
      _pages.open(AppRoutes.compareReports, arguments: suggestion.reference);

  @override
  void dispose() {
    _session.removeListener(notifyListeners);
    super.dispose();
  }
}
