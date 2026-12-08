import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/shared/utils/ph_phone.dart';

void main() {
  group('Philippine numbers are stored one way', () {
    final Map<String, String> same = {
      '09171234567': '09171234567',
      '0917 123 4567': '09171234567',
      '0917-123-4567': '09171234567',
      '+63 917 123 4567': '09171234567',
      '+639171234567': '09171234567',
      '639171234567': '09171234567',
      '9171234567': '09171234567',
      '(02) 8123 4567': '0281234567',
      '+63 2 8123 4567': '0281234567',
      '(032) 123 4567': '0321234567',
      '8123 4567': '81234567',
      '123 4567': '1234567',
      '+1 202 555 0143': '12025550143',
    };
    same.forEach((typed, stored) {
      test('"$typed" is stored as $stored', () {
        expect(PhPhone.error(typed), isNull);
        expect(PhPhone.normalize(typed), stored);
      });
    });

    test('an empty box is fine: the field is optional', () {
      expect(PhPhone.error(''), isNull);
      expect(PhPhone.error('   '), isNull);
      expect(PhPhone.normalize(''), isNull);
    });
  });

  group('Wrong numbers say what is wrong', () {
    test('a mobile number with too few or too many digits', () {
      expect(PhPhone.error('0917 123 456'), contains('11 digits'));
      expect(PhPhone.error('0917 123 45678'), contains('11 digits'));
    });

    test('a landline without enough digits', () {
      expect(PhPhone.error('02 812'), contains('area code'));
    });

    test('too short or too long without a 0', () {
      expect(PhPhone.error('12345'), isNotNull);
      expect(PhPhone.error('123456789012'), isNotNull);
    });

    test('another country needs 7 to 15 digits', () {
      expect(PhPhone.error('+44 12'), contains('7 to 15'));
    });

    test('every stored number fits the database: 7 to 15 digits', () {
      for (final String typed in [
        '0917 123 4567',
        '(02) 8123 4567',
        '123 4567',
        '+1 202 555 0143',
      ]) {
        final String stored = PhPhone.normalize(typed)!;
        expect(RegExp(r'^[0-9]{7,15}$').hasMatch(stored), isTrue);
      }
    });
  });

  group('Numbers are shown one way', () {
    test('mobile, Metro Manila and provincial landlines', () {
      expect(PhPhone.format('09171234567'), '0917 123 4567');
      expect(PhPhone.format('0281234567'), '(02) 8123 4567');
      expect(PhPhone.format('0321234567'), '(032) 123 4567');
      expect(PhPhone.format('81234567'), '8123 4567');
    });

    test('anything else is left as it is', () {
      expect(PhPhone.format('12025550143'), '12025550143');
    });
  });
}
