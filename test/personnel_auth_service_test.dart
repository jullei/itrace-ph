import 'package:flutter_test/flutter_test.dart';
import 'package:itraceph/shared/services/personnel_auth_service.dart';
import 'package:itraceph/slot1_public_access/services/account_service.dart';

/// Counts log outs, to check the personnel screens end the real log in.
class _CountingAccounts extends DemoAccountService {
  int logOuts = 0;

  @override
  Future<void> logOut() async {
    logOuts++;
  }
}

void main() {
  test('Log out on the personnel screens ends the account\'s log in', () async {
    final _CountingAccounts accounts = _CountingAccounts();
    accountService = accounts;
    addTearDown(() => accountService = DemoAccountService());

    await personnelAuthService.signOut(demoPersonnelId);
    expect(accounts.logOuts, 1);
  });

  test('The personnel screens get the signed-in ID', () async {
    expect(await personnelAuthService.signIn(), demoPersonnelId);
  });
}
