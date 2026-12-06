import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/slot1_public_access/utils/grouped_digits_formatter.dart';

TextEditingValue value(String text, [int? cursor]) => TextEditingValue(
  text: text,
  selection: TextSelection.collapsed(offset: cursor ?? text.length),
);

/// Types [digits] one at a time at the end, as a keyboard would.
TextEditingValue typeAll(GroupedDigitsFormatter formatter, String digits) {
  TextEditingValue current = TextEditingValue.empty;
  for (final digit in digits.split('')) {
    current = formatter.formatEditUpdate(
      current,
      value(current.text + digit),
    );
  }
  return current;
}

void main() {
  group('Contact number', () {
    final GroupedDigitsFormatter formatter =
        GroupedDigitsFormatter.contactNumber();

    test('is spaced 4-3-4 while typed, cursor at the end', () {
      final TextEditingValue result = typeAll(formatter, '09171234567');
      expect(result.text, '0917 123 4567');
      expect(result.selection.baseOffset, result.text.length);
    });

    test('drops other characters and stops at 11 digits', () {
      final TextEditingValue result = formatter.formatEditUpdate(
        TextEditingValue.empty,
        value('+0917-123-45678'),
      );
      expect(result.text, '0917 123 4567');
    });

    test('backspace on a space deletes the digit before it', () {
      // "0917 |123": the cursor is right after the space.
      final TextEditingValue result = formatter.formatEditUpdate(
        value('0917 123', 5),
        value('0917123', 4),
      );
      expect(result.text, '0911 23');
      expect(result.selection.baseOffset, 3);
    });

    test('typing in the middle keeps the cursor after the new digit', () {
      // "09|17 123" + "5"
      final TextEditingValue result = formatter.formatEditUpdate(
        value('0917 123', 2),
        value('09517 123', 3),
      );
      expect(result.text, '0951 712 3');
      expect(result.selection.baseOffset, 3);
    });
  });

  test('Birthdate is written MM / DD / YYYY', () {
    final TextEditingValue result = typeAll(
      GroupedDigitsFormatter.birthdate(),
      '10302005',
    );
    expect(result.text, '10 / 30 / 2005');
  });
}
