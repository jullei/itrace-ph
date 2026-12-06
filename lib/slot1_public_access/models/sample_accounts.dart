import 'account.dart';
/// Every demo account uses [demoPassword]. The README lists them.
const String demoPassword = 'Demo@1234';

const String demoVerificationCode = '123456';

const List<DemoAccount> sampleAccounts = [
  DemoAccount(
    email: 'gabrielle.lim@gmail.com',
    password: demoPassword,
    role: AccountRole.reportingUser,
    contactNumber: '09171234567',
  ),
  DemoAccount(
    email: 'j.reyes@email.com',
    password: demoPassword,
    role: AccountRole.authorizedOfficer,
  ),
  DemoAccount(
    email: 'm.santos@itraceph.gov.ph',
    password: demoPassword,
    role: AccountRole.admin,
  ),
  // Shown as suspended on the Admin's User Management screen 
  DemoAccount(
    email: 'jdp.acc01@email.com',
    password: demoPassword,
    role: AccountRole.reportingUser,
    status: AccountStatus.suspended,
  ),
];

/// Emails with a confirmed restriction, and the reason shown 
const Map<String, String> sampleRestrictions = {
  'r.tan.test@email.com':
      'Confirmed platform misuse: fraudulent report activity',
};
