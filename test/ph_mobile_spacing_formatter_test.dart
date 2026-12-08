import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/shared/utils/ph_mobile_spacing_formatter.dart';
import 'package:itraceph/shared/utils/ph_phone.dart';

TextEditingValue value(String text, [int? cursor]) => TextEditingValue(
  text: text,
  selection: TextSelection.collapsed(offset: cursor ?? text.length),
);

/// Types [characters] one at a time at the end, as a keyboard would.
TextEditingValue typeAll(String characters) {
  final PhMobileSpacingFormatter formatter = PhMobileSpacingFormatter();
  TextEditingValue current = TextEditingValue.empty;
  for (final String character in characters.split('')) {
    current = formatter.formatEditUpdate(
      current,
      value(current.text + character),
    );
  }
  return current;
}

void main() {
  group('Scammer contact no. spaces a mobile number while it is typed', () {
    test('09170000000 becomes 0917 000 0000, cursor at the end', () {
      final TextEditingValue result = typeAll('09170000000');
      expect(result.text, '0917 000 0000');
      expect(result.selection.baseOffset, result.text.length);
      expect(PhPhone.normalize(result.text), '09170000000');
    });

    test('The spaces appear as the groups fill', () {
      expect(typeAll('0917').text, '0917');
      expect(typeAll('09170').text, '0917 0');
      expect(typeAll('0917000').text, '0917 000');
      expect(typeAll('09170000').text, '0917 000 0');
    });

    test('It stops at 11 digits', () {
      expect(typeAll('0917000000099').text, '0917 000 0000');
    });

    test('A pasted number is spaced the same way', () {
      final TextEditingValue result = PhMobileSpacingFormatter()
          .formatEditUpdate(TextEditingValue.empty, value('0917-000-0000'));
      expect(result.text, '0917 000 0000');
    });

    test('Backspace on a space deletes the digit before it', () {
      // "0917 |000": the cursor is right after the space.
      final TextEditingValue result = PhMobileSpacingFormatter()
          .formatEditUpdate(value('0917 000', 5), value('0917000', 4));
      expect(result.text, '0910 00');
      expect(result.selection.baseOffset, 3);
    });
  });

  group('Other numbers stay as typed', () {
    const List<String> typed = [
      '+639170000000',
      '+63 917 000 0000',
      '(02) 8123 4567',
      '0281234567',
      '8123 4567',
      '9170000000',
    ];
    for (final String number in typed) {
      test('"$number"', () {
        expect(typeAll(number).text, number);
        expect(PhPhone.error(number), isNull);
      });
    }
  });
}
