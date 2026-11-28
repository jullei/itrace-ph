import '../models/personnel_access_profile.dart';
import '../models/sample_personnel_access.dart';

/// Where a person's account and role permissions come from (Figma 5.12).
///
/// Read-only: permissions are set by an administrator elsewhere. Controllers
/// only see this interface; a backend version can replace
/// [personnelAccessSource] later.
abstract interface class PersonnelAccessSource {
  /// The account and permissions of [personnelId], or null if unknown.
  PersonnelAccessProfile? find(String personnelId);
}

/// Reads the static sample account. No network, no storage.
class SamplePersonnelAccessSource implements PersonnelAccessSource {
  const SamplePersonnelAccessSource();

  @override
  PersonnelAccessProfile? find(String personnelId) =>
      samplePersonnelAccess[personnelId];
}

/// The source the app uses. Replace this one line to use a backend.
const PersonnelAccessSource personnelAccessSource =
    SamplePersonnelAccessSource();
