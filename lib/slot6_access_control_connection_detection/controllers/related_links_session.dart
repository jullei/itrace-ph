import 'package:flutter/foundation.dart';

import '../models/case_link.dart';

/// What was done with related-incident suggestions, while the app runs.
///
/// SESSION ONLY: nothing is saved and no one is notified. Restarting the app
/// starts again from the sample data. The app owns one instance, shared
/// through RelatedLinksScope.
class RelatedLinksSession extends ChangeNotifier {
  final Set<String> _dismissed = {};
  final Map<String, String> _reasons = {};

  /// Links by the suggested match's reference.
  final Map<String, CaseLink> _links = {};

  bool isDismissed(String reference) => _dismissed.contains(reference);

  /// The reason given when [reference] was dismissed, if any.
  String? reasonFor(String reference) => _reasons[reference];

  /// Hides a suggestion. The reason is kept only in this session; nothing is
  /// recorded anywhere.
  void dismiss(String reference, {String? reason}) {
    final bool isNew = _dismissed.add(reference);
    if (reason != null) _reasons[reference] = reason;
    if (isNew) notifyListeners();
  }

  /// Shows a dismissed suggestion again, for Undo. Forgets its reason.
  void restore(String reference) {
    _reasons.remove(reference);
    if (_dismissed.remove(reference)) notifyListeners();
  }

  /// Whether the suggestion [reference] was linked into a case.
  bool isLinked(String reference) => _links.containsKey(reference);

  CaseLink? linkFor(String reference) => _links[reference];

  /// Links made into [caseNumber], oldest first.
  List<CaseLink> linksInto(String caseNumber) => [
    for (final link in _links.values)
      if (link.caseNumber == caseNumber) link,
  ];

  /// Records that the suggestion [reference] was linked. There is no Undo.
  ///
  /// Returns false, changing nothing, if it was already linked.
  bool link(String reference, CaseLink link) {
    if (_links.containsKey(reference)) return false;
    _links[reference] = link;
    notifyListeners();
    return true;
  }
}
