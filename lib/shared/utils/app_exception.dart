/// An error with a message that is safe to show to the user.
///
/// Services convert technical errors (such as Firebase errors) into this type.
class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The server refused the request because this officer may not see it (403
/// access_blocked). Screens show Access Denied instead of a plain error.
class AccessBlockedException extends AppException {
  const AccessBlockedException(super.message);
}
