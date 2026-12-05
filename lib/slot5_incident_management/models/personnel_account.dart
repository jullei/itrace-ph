/// The kind of account someone signs in with.
enum PersonnelAccountType {
  authorizedPersonnel('Authorized Personnel');

  const PersonnelAccountType(this.label);

  /// As shown on the account card.
  final String label;
}

/// What a person does in the agency. It decides their permissions.
enum PersonnelRole {
  authorizedOfficer('Authorized Officer'),
  admin('Admin');

  const PersonnelRole(this.label);

  final String label;
}

/// A signed-in member of personnel, as Figma 5.12 shows them.
class PersonnelAccount {
  const PersonnelAccount({
    required this.id,
    required this.name,
    required this.initials,
    required this.accountType,
    required this.role,
    this.assignedCaseNumber,
  });

  /// For example "PER-0001".
  final String id;

  /// For example "Officer J. Reyes".
  final String name;

  /// For example "JR", shown in the avatar.
  final String initials;
  final PersonnelAccountType accountType;
  final PersonnelRole role;

  /// The case this person works on, for example "CASE-021", if any.
  final String? assignedCaseNumber;
}
