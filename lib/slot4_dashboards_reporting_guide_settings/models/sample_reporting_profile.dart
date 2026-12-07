import 'reporting_profile.dart';
import 'sample_reporting_dashboard.dart';

/// SAMPLE DATA for builds without a backend: the demo Reporting User of
/// Figma 4.13 and 4.14. Not a real person; the mobile number is invented.
ReportingProfile sampleReportingProfile() => ReportingProfile(
  details: PersonalInformation(
    firstName: 'Gabrielle',
    surname: 'Lim',
    city: 'Quezon City',
    birthdate: DateTime(1990, 10, 14),
    sex: 'Female',
  ),
  email: sampleReportingUserEmail,
  contactNumber: '09171234567',
  pushNotifications: true,
);
