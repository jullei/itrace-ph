import 'account.dart';

/// SAMPLE DATA for the prototype. These are invented accounts taken from the
/// Figma sample screens, not real people, and the password is a demo value.
///
/// Every demo account uses [demoPassword]. The README lists them.
const String demoPassword = 'Demo@1234';

/// The verification code every demo email or SMS "sends". Nothing is sent.
const String demoVerificationCode = '123456';

const List<DemoAccount> sampleAccounts = [
  DemoAccount(
    email: 'gabrielle.lim@gmail.com',
    password: demoPassword,
    role: AccountRole.reportingUser,
    name: 'Gabrielle Lim',
    contactNumber: '09171234567',
  ),
  DemoAccount(
    email: 'j.reyes@email.com',
    password: demoPassword,
    role: AccountRole.authorizedOfficer,
    name: 'J. Reyes',
  ),
  DemoAccount(
    email: 'm.santos@itraceph.gov.ph',
    password: demoPassword,
    role: AccountRole.admin,
    name: 'M. Santos',
  ),
  // Shown as suspended on the Admin's User Management screen (Figma 4.35).
  DemoAccount(
    email: 'jdp.acc01@email.com',
    password: demoPassword,
    role: AccountRole.reportingUser,
    status: AccountStatus.suspended,
  ),
];

/// Emails with a confirmed restriction, and the reason shown (Figma 1.3.9).
const Map<String, String> sampleRestrictions = {
  'r.tan.test@email.com':
      'Confirmed platform misuse: fraudulent report activity',
};
