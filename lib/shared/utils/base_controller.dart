import 'package:flutter/foundation.dart';

import 'app_exception.dart';

/// Parent of all controllers. Handles the loading and error states.
///
/// Views rebuild automatically by wrapping their UI in a ListenableBuilder.
abstract class BaseController extends ChangeNotifier {
  bool _isLoading = false;
  String? _errorMessage;
  bool _isDisposed = false;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Runs [action] and updates the loading and error states.
  ///
  /// Returns true if it succeeded. Ignored if another action is running.
  @protected
  Future<bool> runAction(Future<void> Function() action) async {
    if (_isLoading) return false;

    _isLoading = true;
    _errorMessage = null;
    _notify();

    try {
      await action();
      return true;
    } on AppException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (error, stackTrace) {
      // Log details for developers, but show users a simple message.
      debugPrint('Unexpected error: $error\n$stackTrace');
      _errorMessage = 'Something went wrong. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  // The screen may close before an action finishes, so check first.
  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
