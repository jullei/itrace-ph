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
}
