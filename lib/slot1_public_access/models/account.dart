import 'package:flutter/widgets.dart' show StringCharacters;

/// The three roles of iTracePH (Final Paper 2.2). No other roles exist.
enum AccountRole { reportingUser, authorizedOfficer, admin }

/// Whether an account may log in (Final Paper 2.3.1, Account Status Checks).
enum AccountStatus { active, suspended }

/// One account the demo log-in knows about.
///
/// SAMPLE DATA ONLY. Nothing here is a real person or a real password.
class DemoAccount {
  const DemoAccount({
    required this.email,
    required this.password,
    required this.role,
    this.name,
    this.status = AccountStatus.active,
    this.contactNumber,
  });

  final String email;
  final String password;
  final AccountRole role;

  /// The person's name, shown after log in.
  final String? name;
  final AccountStatus status;

  /// The registered mobile number, used for the SMS code.
  final String? contactNumber;

  DemoAccount withPassword(String newPassword) => DemoAccount(
    email: email,
    password: newPassword,
    role: role,
    name: name,
    status: status,
    contactNumber: contactNumber,
  );
}

/// Who is signed in: what the account itself holds, read at log in.
///
/// The name is what the person gave when registering (first name and
/// surname) or what the Admin entered for an officer; the email is the one
/// they log in with; the role decides the dashboard.
class AccountProfile {
  const AccountProfile({
    required this.name,
    required this.email,
    required this.role,
    this.city,
  });

  /// For example "Abby Chu".
  final String name;
  final String email;
  final AccountRole role;

  /// The city of a Reporting User or an officer. None for the Admin.
  final String? city;

  /// "AC" for Abby Chu: the first letters of the first and last names.
  String get initials => initialsOf(name);

  /// The first letters of the first and last words of [name], in capitals:
  /// "Abby Chu" → "AC", "Maria Clara Santos" → "MS", "J. Reyes" → "JR",
  /// "Cher" → "C".
  static String initialsOf(String name) {
    final List<String> words = name
        .trim()
        .split(RegExp(r'\s+'))
        .map((word) => word.replaceAll(RegExp(r'[^\p{L}]', unicode: true), ''))
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.isEmpty) return '';
    final String first = words.first.characters.first;
    if (words.length == 1) return first.toUpperCase();
    return (first + words.last.characters.first).toUpperCase();
  }
}

/// What a visitor typed on the Create Account form, after it passed every
/// check. Kept only in memory until the code is verified.
class RegistrationDetails {
  const RegistrationDetails({
    required this.firstName,
    this.middleName = '',
    required this.surname,
    required this.birthdate,
    required this.sex,
    required this.email,
    required this.contactNumber,
    required this.city,
    required this.password,
    this.pushNotifications = false,
    this.emailNotifications = false,
    this.codeAgeSeconds = 0,
  });

  final String firstName;
  final String middleName;
  final String surname;
  final DateTime birthdate;
  final String sex;
  final String email;
  final String contactNumber;
  final String city;
  final String password;
  final bool pushNotifications;
  final bool emailNotifications;

  /// How many seconds ago the registration code was sent when the code page
  /// opens. It is 0 for a fresh code, and larger when the server says a code
  /// was sent less than a minute ago, so the countdowns match that code.
  final int codeAgeSeconds;

  RegistrationDetails withCodeAge(int seconds) => RegistrationDetails(
    firstName: firstName,
    middleName: middleName,
    surname: surname,
    birthdate: birthdate,
    sex: sex,
    email: email,
    contactNumber: contactNumber,
    city: city,
    password: password,
    pushNotifications: pushNotifications,
    emailNotifications: emailNotifications,
    codeAgeSeconds: seconds,
  );
}

/// Where a registration code is sent.
enum CodeChannel { email, sms }