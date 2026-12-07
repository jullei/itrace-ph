import '../../slot1_public_access/models/account.dart';
import 'personnel_access_profile.dart';
import 'personnel_account.dart';
import 'role_permission.dart';

/// The account and permissions of the person who really signed in, built
/// from the [AccountProfile] the log in gave the session (Figma 5.12).
///
/// The name, email, role and city are the person's own. The permission list
/// is the officer's, from the Final Paper; it is only shown, never enforced
/// here (the backend does that).
PersonnelAccessProfile sessionPersonnelAccess(
  String personnelId,
  AccountProfile profile,
) {
  final String city = profile.city ?? '';
  final String where = city.isEmpty ? 'your city' : city;
  return PersonnelAccessProfile(
    account: PersonnelAccount(
      id: personnelId,
      name: profile.name,
      initials: profile.initials,
      accountType: PersonnelAccountType.authorizedPersonnel,
      role: profile.role == AccountRole.admin
          ? PersonnelRole.admin
          : PersonnelRole.authorizedOfficer,
      email: profile.email,
      city: city,
    ),
    permissions: [
      RolePermission(
        id: 'review-city-reports',
        label: 'Review reports for $where',
        isAllowed: true,
      ),
      const RolePermission(
        id: 'decide-reports',
        label: 'Screen, request info or reject reports',
        isAllowed: true,
      ),
      const RolePermission(
        id: 'open-records',
        label: 'Open Incident Records',
        isAllowed: true,
      ),
      const RolePermission(
        id: 'link-related-incidents',
        label: 'Identify and link related incidents',
        isAllowed: true,
      ),
      const RolePermission(
        id: 'open-accessible-evidence',
        label: 'Open evidence on reports you can access',
        isAllowed: true,
      ),
      const RolePermission(
        id: 'search-verified-ncr',
        label: 'Search Verified reports in all NCR cities',
        isAllowed: true,
      ),
      const RolePermission(
        id: 'manage-other-city-evidence',
        label: 'Managing evidence for other cities\u2019 reports',
        isAllowed: false,
      ),
      const RolePermission(
        id: 'see-other-city-reporter',
        label: 'Reporting User info for other cities',
        isAllowed: false,
      ),
      const RolePermission(
        id: 'final-verification',
        label: 'Final QA / HR verification',
        isAllowed: false,
      ),
      const RolePermission(
        id: 'change-own-access',
        label: 'Changing your own access',
        isAllowed: false,
      ),
    ],
  );
}
