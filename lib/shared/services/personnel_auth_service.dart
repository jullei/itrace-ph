import '../../slot1_public_access/services/account_service.dart';

/// Signs personnel in and out.
///
/// Controllers only see this interface. The email and password are checked
/// on the Log In page (Slot 1); this gives the personnel screens the signed-in
/// person's ID and ends the log in at Log out.
abstract interface class PersonnelAuthService {
  /// Returns the signed-in person's ID, after the Log In page accepted them.
  Future<String?> signIn();

  /// Signs [personnelId] out.
  Future<void> signOut(String personnelId);
}

/// The ID of the demonstration officer, Officer J. Reyes.
const String demoPersonnelId = 'PER-0001';

/// NOT AUTHENTICATION. Checks nothing, contacts nothing and saves nothing:
/// every sign-in becomes the demonstration officer.
class DemoPersonnelAuthService implements PersonnelAuthService {
  const DemoPersonnelAuthService();

  @override
  Future<String?> signIn() async => demoPersonnelId;

  @override
  Future<void> signOut(String personnelId) async {}
}

/// Log out through the account service (Slot 1): it ends the log in and the
/// backend session, so the backend no longer accepts the old token. The ID
/// is the one the personnel screens' sample sources use.
class AccountPersonnelAuthService implements PersonnelAuthService {
  const AccountPersonnelAuthService();

  @override
  Future<String?> signIn() async => demoPersonnelId;

  @override
  Future<void> signOut(String personnelId) => accountService.logOut();
}

/// The service the app uses.
const PersonnelAuthService personnelAuthService = AccountPersonnelAuthService();
