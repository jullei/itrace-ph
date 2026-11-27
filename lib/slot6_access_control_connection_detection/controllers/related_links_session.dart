import 'package:flutter/foundation.dart';

/// What was done with related-incident suggestions, while the app runs.
///
/// SESSION ONLY: nothing is saved. Restarting the app starts again from the
/// sample data. The app owns one instance, shared through RelatedLinksScope.
class RelatedLinksSession extends ChangeNotifier {
  final Set<String> _dismissed = {};
  final Map<String, String> _reasons = {};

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
}
