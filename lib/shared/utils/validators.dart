/// Form validation helpers. Each returns an error message, or null if valid.
abstract final class Validators {
  // Simple format check: text@text.text
  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static String? required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required.';
    }
    return null;
  }

  static String? email(String? value) {
    final String? requiredError = required(value);
    if (requiredError != null) return requiredError;

    if (!_emailPattern.hasMatch(value!.trim())) {
      return 'Enter a valid email address.';
    }
    return null;
  }
}
