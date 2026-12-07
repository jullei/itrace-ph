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
        'Register as a Reporting User by providing your First Name, Surname, '
        'Email Address, Contact Number, Birthdate, Sex, City/Municipality, '
        'and Password.',
  ),
  GuideStep(
    title: 'Verify with a one-time code',
    description:
        'Enter the 6-digit code sent to your registered email. It expires '
        'in 5 minutes. You may request a new code after 1 minute.',
  ),
  GuideStep(
    title: 'Log in',
    description:
        'Log in with your email and password to access your personal '
        'dashboard.',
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
