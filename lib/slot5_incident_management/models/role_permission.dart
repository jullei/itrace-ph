/// One thing a role may or may not do (Figma 5.12 "My Access").
///
/// Permissions are set by an administrator. This app only shows them: it
/// does not enforce them, and no one can change their own.
class RolePermission {
  const RolePermission({
    required this.id,
    required this.label,
    required this.isAllowed,
  });

  /// For example "view-all-reports".
  final String id;

  /// For example "View and review all submitted reports".
  final String label;

  /// Whether the role may do this. Otherwise it is restricted.
  final bool isAllowed;
}
