import 'package:flutter/widgets.dart';

/// Opens pages one at a time, so a quick double tap opens only one page.
class PageOpener {
  PageOpener(this._navigator);

  final NavigatorState _navigator;
  bool _isNavigating = false;

  /// Opens [route]. Ignores extra calls until the user returns.
  Future<void> open(String route) async {
    if (_isNavigating) return;

    _isNavigating = true;
    try {
      await _navigator.pushNamed(route);
    } finally {
      _isNavigating = false;
    }
  }
}
