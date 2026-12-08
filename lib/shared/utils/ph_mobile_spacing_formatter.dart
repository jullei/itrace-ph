import 'package:flutter/services.dart';

import '../../slot1_public_access/utils/grouped_digits_formatter.dart';

/// Puts the spaces in a mobile number while it is typed: 0917 000 0000.
///
/// Only a number that starts with 09 is spaced, the same way as the Contact
/// Number box at registration. Anything else, such as a landline or a number
/// typed with +63, stays as typed, so every form that PhPhone accepts can
/// still be entered.
class PhMobileSpacingFormatter extends TextInputFormatter {
  final GroupedDigitsFormatter _mobile = GroupedDigitsFormatter.contactNumber();

  static final RegExp _nonDigit = RegExp(r'\D');

  /// Whether [text] is a mobile number typed the local way: 09 first, and
  /// no + in front.
  static bool isLocalMobile(String text) {
    final String typed = text.trimLeft();
    if (typed.startsWith('+')) return false;
    return typed.replaceAll(_nonDigit, '').startsWith('09');
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return isLocalMobile(newValue.text)
        ? _mobile.formatEditUpdate(oldValue, newValue)
        : newValue;
  }
}
