import 'package:flutter/foundation.dart';

/// What was done with related-incident suggestions, while the app runs.
///
/// SESSION ONLY: nothing is saved. Restarting the app starts again from the
/// sample data. The app owns one instance, shared through RelatedLinksScope.
class RelatedLinksSession extends ChangeNotifier {
  final Set<String> _dismissed = {};

  bool isDismissed(String reference) => _dismissed.contains(reference);

  /// Hides a suggestion. Nothing is recorded anywhere.
  void dismiss(String reference) {
    if (_dismissed.add(reference)) notifyListeners();
  }

  /// Shows a dismissed suggestion again, for Undo.
  void restore(String reference) {
    if (_dismissed.remove(reference)) notifyListeners();
  }
}
