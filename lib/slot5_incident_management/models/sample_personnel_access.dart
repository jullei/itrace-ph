import '../../shared/services/personnel_auth_service.dart';
import 'personnel_access_profile.dart';
import 'personnel_account.dart';
import 'role_permission.dart';

// STATIC SAMPLE DATA copied from Figma 5.12, for frontend demonstration only.
// The officer and permissions are fictional and nothing is enforced.

/// SAMPLE account and permissions, by personnel ID.
const Map<String, PersonnelAccessProfile> samplePersonnelAccess = {
  demoPersonnelId: PersonnelAccessProfile(
    account: PersonnelAccount(
      id: demoPersonnelId,
      name: 'Officer J. Reyes',
      initials: 'JR',
      accountType: PersonnelAccountType.authorizedPersonnel,
      role: PersonnelRole.authorizedOfficer,
      email: 'j.reyes@email.com',
      city: 'Quezon City',
      assignedCaseNumber: 'CASE-021',
    ),
    permissions: [
      RolePermission(
        id: 'review-city-reports',
        label: 'Review reports for Quezon City',
        isAllowed: true,
      ),
      RolePermission(
        id: 'decide-reports',
        label: 'Screen, request info or reject reports',
        isAllowed: true,
      ),
      RolePermission(
        id: 'open-records',
        label: 'Open Incident Records',
        isAllowed: true,
      ),
      RolePermission(
        id: 'link-related-incidents',
        label: 'Identify and link related incidents',
        isAllowed: true,
      ),
      RolePermission(
        id: 'open-accessible-evidence',
        label: 'Open evidence on reports you can access',
        isAllowed: true,
      ),
      RolePermission(
        id: 'search-verified-ncr',
        label: 'Search Verified reports in all NCR cities',
        isAllowed: true,
      ),
      RolePermission(
        id: 'manage-other-city-evidence',
        label: 'Managing evidence for other cities’ reports',
        isAllowed: false,
      ),
      RolePermission(
        id: 'see-other-city-reporter',
        label: 'Reporting User info for other cities',
        isAllowed: false,
      ),
      RolePermission(
        id: 'final-verification',
        label: 'Final QA / HR verification',
        isAllowed: false,
      ),
      RolePermission(
        id: 'change-own-access',
        label: 'Changing your own access',
        isAllowed: false,
      ),
    ],
  ),
};
