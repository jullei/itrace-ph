import 'package:flutter/widgets.dart';

/// Opens pages one at a time, so a quick double tap opens only one page.
class PageOpener {
  PageOpener(this._navigator);

  final NavigatorState _navigator;
  bool _isNavigating = false;

  /// Opens [route]. Ignores extra calls until the user returns.
  ///
  /// [arguments] can say what to show, for example a report's reference.
  Future<void> open(String route, {Object? arguments}) async {
    if (_isNavigating) return;

    _isNavigating = true;
    try {
      await _navigator.pushNamed(route, arguments: arguments);
    } finally {
      _isNavigating = false;
    }
  }

  /// Like [open], but completes with the value the page closed with.
  ///
  /// Completes with null when the page closes without a value, for example
  /// with Back, or when an extra call is ignored.
  Future<Object?> openForResult(String route, {Object? arguments}) async {
    if (_isNavigating) return null;

    _isNavigating = true;
    try {
      return await _navigator.pushNamed<Object?>(route, arguments: arguments);
    } finally {
      _isNavigating = false;
    }
  }
}
