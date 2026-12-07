/// One numbered step on the public Guide page.
class GuideStep {
  const GuideStep({required this.title, required this.description});

  final String title;
  final String description;
}

/// The two tabs of the Guide page (Figma 1.7).
enum GuideTab {
  getStarted('Get started'),
  fileReport('File a report');

  const GuideTab(this.label);

  final String label;
}

// Fixed text from Figma 1.7.1 and 1.7.2.

const List<GuideStep> getStartedSteps = [
  GuideStep(
    title: 'Create an account',
    description:
        'Register as a Reporting User by providing your personal information, '
        'including your name, email address, contact number, birthdate, sex, '
        'city/municipality, and password.',
  ),
  GuideStep(
    title: 'Verify your email',
    description:
        'Enter the 6-digit verification code sent to your registered email '
        'address. The code expires in 5 minutes. You may request a new code '
        'after 1 minute.',
  ),
  GuideStep(
    title: 'Secure your account',
    description:
        'Create a strong password and keep your login credentials and '
        'verification codes private. Never share your password or OTP with '
        'anyone.',
  ),
  GuideStep(
    title: 'Log in and track your reports',
    description:
        'Log in using your registered email address and password to access '
        'your personal dashboard, submit incident reports, and monitor their '
        'status and updates.',
  ),
];

const List<GuideStep> fileReportSteps = [
  GuideStep(
    title: 'Secure your evidence',
    description: 'Save chat, receipt, and profile screenshots.',
  ),
  GuideStep(
    title: 'Contact your bank or e-wallet',
    description:
        'Have the reference number and amount ready. Call only the official '
        'hotline.',
  ),
  GuideStep(
    title: 'Choose where to report',
    description:
        'PNP-ACG, NBI Cybercrime, CICC, or Bangko Sentral ng Pilipinas.',
  ),
  GuideStep(
    title: 'File your report on iTracePH',
    description: 'Log in, choose the incident type, and submit the form.',
  ),
];

const String dataPrivacyTitle = 'Data Privacy and Security';

const String dataPrivacyText =
    'iTracePH collects and processes personal information solely for report '
    'submission, verification, tracking, and related system operations, in '
    'accordance with the Data Privacy Act of 2012 (RA 10173).\n\n'
    'Never disclose your OTP, password, or other confidential account '
    'information to anyone, including individuals claiming to represent '
    'iTracePH. iTracePH will never ask you to share these credentials with '
    'third parties.';
