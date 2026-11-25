/// An error with a message that is safe to show to the user.
///
/// Services convert technical errors (such as Firebase errors) into this type.
class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}
