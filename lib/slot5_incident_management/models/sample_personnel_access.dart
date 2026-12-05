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
      assignedCaseNumber: 'CASE-021',
    ),
    permissions: [
      RolePermission(
        id: 'view-all-reports',
        label: 'View and review all submitted reports',
        isAllowed: true,
      ),
      RolePermission(
        id: 'decide-reports',
        label: 'Verify, reject or request information',
        isAllowed: true,
      ),
      RolePermission(
        id: 'manage-records',
        label: 'Manage incident records and status',
        isAllowed: true,
      ),
      RolePermission(
        id: 'link-related-incidents',
        label: 'Identify and link related incidents',
        isAllowed: true,
      ),
      RolePermission(
        id: 'open-assigned-evidence',
        label: 'Open evidence on reports assigned to you',
        isAllowed: true,
      ),
      RolePermission(
        id: 'see-anonymous-identity',
        label: 'Identity of anonymous reporters',
        isAllowed: false,
      ),
      RolePermission(
        id: 'open-unassigned-evidence',
        label: 'Evidence on reports not assigned to you',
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
