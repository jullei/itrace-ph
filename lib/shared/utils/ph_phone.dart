/// Philippine contact numbers: checks what was typed, stores one form and
/// shows one form, so the same number always looks and matches the same.
///
/// Stored: digits only, as the database expects (7 to 15 digits), with the
/// country code turned into the leading 0: "+63 917 123 4567" is stored as
/// "09171234567". Related Incidents matches reports by this exact value, so
/// one number typed two ways must not end up as two different numbers.
///
/// Accepted:
/// * mobile: 0917 123 4567, +63 917 123 4567, 917 123 4567;
/// * landline with area code: (02) 8123 4567, (032) 123 4567, +63 2 8123 4567;
/// * landline without area code: 8123 4567 or 123 4567;
/// * a number from another country, typed with "+" and its country code.
abstract final class PhPhone {
  static final RegExp _nonDigit = RegExp(r'\D');

  /// What may be typed in the box: digits, spaces, +, -, ( and ).
  static final RegExp allowedCharacters = RegExp(r'[0-9+\-() ]');

  /// Room for "+63 (02) 8123 4567" and similar.
  static const int maxTypedLength = 20;

  static const String mobileHint = '0917 123 4567';
  static const String help =
      'Mobile, like 0917 123 4567, or landline, like (02) 8123 4567.';

  /// The digits to store, or null when [input] is not a valid number. An
  /// empty box is valid (the field is optional) and gives null too.
  static String? normalize(String input) =>
      _check(input).$1;

  /// The message to show under the box, or null when it is valid or empty.
  static String? error(String input) => _check(input).$2;

  static (String?, String?) _check(String input) {
    final String text = input.trim();
    if (text.isEmpty) return (null, null);
    final bool hasPlus = text.startsWith('+');
    String digits = text.replaceAll(_nonDigit, '');

    // Philippine country code: +63 917… becomes 0917….
    if (digits.startsWith('63') && (hasPlus || _isPhAfterCountryCode(digits))) {
      digits = '0${digits.substring(2)}';
    } else if (hasPlus) {
      // Another country: the database keeps 7 to 15 digits.
      return digits.length >= 7 && digits.length <= 15
          ? (digits, null)
          : (null, 'Enter 7 to 15 digits after the country code.');
    }

    // A mobile number typed without its first 0.
    if (digits.length == 10 && digits.startsWith('9')) digits = '0$digits';

    if (digits.startsWith('09')) {
      return digits.length == 11
          ? (digits, null)
          : (null, 'A mobile number has 11 digits, like 0917 123 4567.');
    }
    if (digits.startsWith('0')) {
      return digits.length == 9 || digits.length == 10
          ? (digits, null)
          : (null, 'Enter the area code and number, like (02) 8123 4567.');
    }
    if (digits.length == 7 || digits.length == 8) return (digits, null);
    return (
      null,
      'Enter a mobile number, like 0917 123 4567, or a landline, like '
          '(02) 8123 4567.',
    );
  }

  /// "63" then a mobile (9 + 9 digits) or a landline (area code + number).
  static bool _isPhAfterCountryCode(String digits) =>
      (digits.length == 12 && digits[2] == '9') ||
      ((digits.length == 10 || digits.length == 11) && digits[2] != '9');

  /// How a stored number is shown: "0917 123 4567", "(02) 8123 4567",
  /// "(032) 123 4567", "8123 4567". Anything else is shown as it is.
  static String format(String stored) {
    final String d = stored.replaceAll(_nonDigit, '');
    if (d.length == 11 && d.startsWith('09')) {
      return '${d.substring(0, 4)} ${d.substring(4, 7)} ${d.substring(7)}';
    }
    if (d.length == 10 && d.startsWith('02')) {
      return '(02) ${d.substring(2, 6)} ${d.substring(6)}';
    }
    if ((d.length == 10 || d.length == 9) && d.startsWith('0')) {
      return '(${d.substring(0, 3)}) ${d.substring(3, d.length - 4)} '
          '${d.substring(d.length - 4)}';
    }
    if (d.length == 8 || d.length == 7) {
      return '${d.substring(0, d.length - 4)} ${d.substring(d.length - 4)}';
    }
    return stored.trim();
  }
}
