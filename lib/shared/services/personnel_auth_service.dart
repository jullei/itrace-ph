/// Signs personnel in and out.
///
/// Controllers only see this interface. A backend version replaces
/// [personnelAuthService]; the session and screens stay the same.
abstract interface class PersonnelAuthService {
  /// Signs in and returns the person's ID, or null if sign-in is refused.
  ///
  /// A real version will need the typed email and password. The login
  /// screen does not collect them yet.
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

/// The service the app uses. Replace this one line to use a backend.
const PersonnelAuthService personnelAuthService = DemoPersonnelAuthService();
