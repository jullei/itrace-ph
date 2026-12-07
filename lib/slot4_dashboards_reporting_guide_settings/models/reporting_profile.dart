import '../../slot1_public_access/models/account.dart';

/// The details a Reporting User can change in Personal Information (Final
/// Paper 2.3.4.3): the same fields and rules as Create Account.
class PersonalInformation {
  const PersonalInformation({
    required this.firstName,
    this.middleName = '',
    required this.surname,
    required this.city,
    required this.birthdate,
    required this.sex,
  });

  final String firstName;

  /// Empty when the user has none (it is optional).
  final String middleName;
  final String surname;

  /// The city or municipality within NCR, for example "Quezon City".
  final String city;

  /// Null only for an account that has none yet.
  final DateTime? birthdate;

  /// Female, Male, or Prefer not to say.
  final String sex;

  @override
  bool operator ==(Object other) =>
      other is PersonalInformation &&
      other.firstName == firstName &&
      other.middleName == middleName &&
      other.surname == surname &&
      other.city == city &&
      other.birthdate == birthdate &&
      other.sex == sex;

  @override
  int get hashCode =>
      Object.hash(firstName, middleName, surname, city, birthdate, sex);
}

/// The Reporting User's own account, as Profile & Settings shows it.
class ReportingProfile {
  const ReportingProfile({
    required this.details,
    required this.email,
    this.contactNumber = '',
    this.isEmailVerified = true,
    this.role = AccountRole.reportingUser,
    this.pushNotifications = false,
    this.emailNotifications = false,
  });

  final PersonalInformation details;

  /// The email the account logs in with. Cannot be changed in the app.
  final String email;

  /// The 11-digit mobile number, for example 09171234567. Cannot be changed
  /// in the app.
  final String contactNumber;

  /// The email was verified with the code at registration (Verified badge).
  final bool isEmailVerified;

  /// Assigned by the system; the user cannot change it.
  final AccountRole role;

  /// The switches in Notification Preferences. Both are off unless the user
  /// turned them on at registration or here.
  final bool pushNotifications;
  final bool emailNotifications;

  /// "Gabrielle Lim": the first name and surname, as on the dashboard.
  String get name => [
    details.firstName.trim(),
    details.surname.trim(),
  ].where((word) => word.isNotEmpty).join(' ');

  /// "GL" for Gabrielle Lim.
  String get initials => AccountProfile.initialsOf(name);

  /// "Reporting User".
  String get roleLabel => switch (role) {
    AccountRole.reportingUser => 'Reporting User',
    AccountRole.authorizedOfficer => 'Authorized Officer',
    AccountRole.admin => 'Admin',
  };

  /// "09171234567" → "+63 917 123 4567", as in Figma 4.14.
  String get mobileNumber {
    final String digits = contactNumber.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length != 11 || !digits.startsWith('0')) return contactNumber;
    return '+63 ${digits.substring(1, 4)} ${digits.substring(4, 7)} '
        '${digits.substring(7)}';
  }

  ReportingProfile copyWith({
    PersonalInformation? details,
    bool? pushNotifications,
    bool? emailNotifications,
  }) => ReportingProfile(
    details: details ?? this.details,
    email: email,
    contactNumber: contactNumber,
    isEmailVerified: isEmailVerified,
    role: role,
    pushNotifications: pushNotifications ?? this.pushNotifications,
    emailNotifications: emailNotifications ?? this.emailNotifications,
  );
}
