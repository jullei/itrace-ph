/// The kind of person a permission is for.
enum AccessRole { reporter, officer, admin }

/// Who may open a report's evidence (Figma 6.10).
///
/// This only describes access. Real access must be enforced by a server.
class AccessPermission {
  const AccessPermission({
    required this.id,
    required this.role,
    required this.name,
    required this.scope,
    required this.canOpen,
    required this.isFixed,
  });

  /// Identifies the permission, for example "officer-j-reyes".
  final String id;
  final AccessRole role;

  /// Shown name, for example "J. Reyes". The reporter is only ever
  /// "Reporter": no name, ID or contact.
  final String name;

  /// For example "Officer · assigned".
  final String scope;
  final bool canOpen;

  /// Set by role and cannot be changed here, for example for admins.
  final bool isFixed;
}
