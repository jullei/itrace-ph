/// Checks and text helpers for the log-in and registration forms.
///
/// The rules are those of the Final Paper (2.3.1.4).
abstract final class FormRules {
  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final RegExp _letters = RegExp(
    r"^[A-Za-zÀ-ÿ]+([ '\-.]+[A-Za-zÀ-ÿ]+)*\.?$",
  );
  static final RegExp _digit = RegExp(r'[0-9]');
  static final RegExp _special = RegExp(r'[^A-Za-z0-9\s]');
  static final RegExp _elevenDigits = RegExp(r'^[0-9]{11}$');

  static bool isEmail(String value) => _email.hasMatch(value.trim());

  /// Names: letters, with single spaces, hyphens, apostrophes or periods.
  static bool isName(String value) => _letters.hasMatch(value.trim());

  /// Exactly 11 digits, for example 09171234567.
  static bool isContactNumber(String value) =>
      _elevenDigits.hasMatch(value.replaceAll(' ', ''));

  static bool hasMinLength(String password) => password.length >= 8;
  static bool hasNumber(String password) => _digit.hasMatch(password);
  static bool hasSpecial(String password) => _special.hasMatch(password);

  static bool meetsPasswordRules(String password) =>
      hasMinLength(password) && hasNumber(password) && hasSpecial(password);

  /// The message for the first password rule that is not met, or null.
  static String? passwordRuleError(String password) {
    if (!hasMinLength(password)) return 'Use at least 8 characters.';
    if (!hasNumber(password)) return 'Add at least one number.';
    if (!hasSpecial(password)) return 'Add at least one special character.';
    return null;
  }

  /// Reads "MM / DD / YYYY". Returns null if it is not a real date.
  static DateTime? parseBirthdate(String value) {
    final String digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length != 8) return null;
    final int month = int.parse(digits.substring(0, 2));
    final int day = int.parse(digits.substring(2, 4));
    final int year = int.parse(digits.substring(4));
    if (month < 1 || month > 12 || day < 1) return null;
    final DateTime date = DateTime(year, month, day);
    // DateTime rolls 02/30 over to March, so check it stayed the same.
    if (date.month != month || date.day != day) return null;
    return date;
  }

  /// Writes [date] as "MM / DD / YYYY".
  static String formatBirthdate(DateTime date) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(date.month)} / ${two(date.day)} / ${date.year}';
  }

  /// Whole years between [birthdate] and [today].
  static int age(DateTime birthdate, DateTime today) {
    int years = today.year - birthdate.year;
    final bool beforeBirthday =
        today.month < birthdate.month ||
        (today.month == birthdate.month && today.day < birthdate.day);
    if (beforeBirthday) years--;
    return years;
  }

  /// "gabrielle.lim@gmail.com" → "ga••••••.lim@gmail.com", as in Figma.
  static String maskEmail(String email) {
    final String value = email.trim();
    final int at = value.indexOf('@');
    if (at <= 0) return value;
    final String local = value.substring(0, at);
    final int dot = local.lastIndexOf('.');
    final String start = local.length < 2 ? local : local.substring(0, 2);
    final String end = dot >= 2 ? local.substring(dot) : '';
    return '$start••••••$end${value.substring(at)}';
  }

  /// "09171234567" → "+63 917 ••• 4567", as in Figma.
  static String maskContactNumber(String number) {
    final String digits = number.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length != 11 || !digits.startsWith('0')) return number;
    return '+63 ${digits.substring(1, 4)} ••• ${digits.substring(7)}';
  }

  /// "04:48" for 4 minutes 48 seconds. Never negative.
  static String minutesSeconds(Duration duration) {
    final int total = duration.isNegative ? 0 : duration.inSeconds;
    final String minutes = (total ~/ 60).toString().padLeft(2, '0');
    final String seconds = (total % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
