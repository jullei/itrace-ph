import 'package:flutter/services.dart';

/// Formats digits into groups while they are typed, as "0917 123 4567" or
/// "10 / 30 / 2005".
///
/// Only digits are kept, up to the sum of [groups]. The cursor stays after
/// the same digit it was after, so editing in the middle works, and
/// deleting a separator deletes the digit before it.
class GroupedDigitsFormatter extends TextInputFormatter {
  GroupedDigitsFormatter({required this.groups, required this.separator})
    : _maxDigits = groups.fold(0, (sum, group) => sum + group);

  /// Contact number: 0917 123 4567.
  factory GroupedDigitsFormatter.contactNumber() =>
      GroupedDigitsFormatter(groups: const [4, 3, 4], separator: ' ');

  /// Birthdate: MM / DD / YYYY.
  factory GroupedDigitsFormatter.birthdate() =>
      GroupedDigitsFormatter(groups: const [2, 2, 4], separator: ' / ');

  final List<int> groups;
  final String separator;
  final int _maxDigits;

  static final RegExp _nonDigit = RegExp(r'[^0-9]');

  static String _digits(String text) => text.replaceAll(_nonDigit, '');

  /// [digits] with the separators put in.
  String format(String digits) {
    final StringBuffer text = StringBuffer();
    int boundary = 0;
    int group = 0;
    for (int index = 0; index < digits.length; index++) {
      if (group < groups.length && index == boundary + groups[group]) {
        boundary += groups[group];
        group++;
        text.write(separator);
      }
      text.write(digits[index]);
    }
    return text.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final String text = newValue.text;
    final int cursor = newValue.selection.isValid
        ? newValue.selection.extentOffset.clamp(0, text.length)
        : text.length;

    String digits = _digits(text);
    int digitsBeforeCursor = _digits(text.substring(0, cursor)).length;

    // Backspace removed only a separator: remove the digit before it too.
    final bool removedSeparator =
        text.length < oldValue.text.length &&
        digits == _digits(oldValue.text);
    if (removedSeparator && digitsBeforeCursor > 0) {
      digits =
          digits.substring(0, digitsBeforeCursor - 1) +
          digits.substring(digitsBeforeCursor);
      digitsBeforeCursor--;
    }

    if (digits.length > _maxDigits) digits = digits.substring(0, _maxDigits);
    if (digitsBeforeCursor > digits.length) digitsBeforeCursor = digits.length;

    final String formatted = format(digits);
    // Place the cursor right after the same number of digits.
    final int offset = digitsBeforeCursor == 0
        ? 0
        : format(digits.substring(0, digitsBeforeCursor)).length;

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
