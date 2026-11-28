import 'personnel_account.dart';
import 'role_permission.dart';

/// A signed-in person's account and what their role allows (Figma 5.12).
class PersonnelAccessProfile {
  const PersonnelAccessProfile({
    required this.account,
    required this.permissions,
  });

  final PersonnelAccount account;

  /// In the order the administrator listed them.
  final List<RolePermission> permissions;
}
