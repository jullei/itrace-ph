import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/slot1_public_access/models/account.dart';

void main() {
  group('Initials come from the name the person gave', () {
    for (final (String name, String initials) in [
      ('Abby Chu', 'AC'),
      ('Maria Clara Santos', 'MS'),
      ('J. Reyes', 'JR'),
      ('  abby   chu ', 'AC'),
      ('Ñino Dela Cruz', 'ÑC'),
      ('Cher', 'C'),
      ('', ''),
    ]) {
      test('"$name" → "$initials"', () {
        expect(AccountProfile.initialsOf(name), initials);
      });
    }

    test('a profile gives its own initials', () {
      const AccountProfile carla = AccountProfile(
        name: 'Carla Navarro',
        email: 'c.navarro@itraceph.gov.ph',
        role: AccountRole.authorizedOfficer,
      );
      expect(carla.initials, 'CN');
    });
  });
}
