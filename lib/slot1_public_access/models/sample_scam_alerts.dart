import 'scam_alert.dart';

/// SAMPLE DATA copied from Figma. These are not real or live reports.
const List<ScamAlert> sampleScamAlerts = [
  ScamAlert(
    reference: 'ITP-2026-0120',
    category: ScamAlertCategory.phishing,
    status: ScamAlertStatus.underReview,
    title: 'Phishing link via SMS',
    summary:
        'Fake bank texts claim your account is locked and link to lookalike '
        'portals.',
    postedLabel: 'Nov 18, 2026',
    reportCount: 128,
  ),
  ScamAlert(
    reference: 'ITP-2026-0132',
    category: ScamAlertCategory.onlineSelling,
    status: ScamAlertStatus.newReport,
    title: 'Online selling scam',
    summary:
        'Sellers cut contact right after buyers send e-wallet or bank '
        'transfers.',
    postedLabel: '12 min ago',
    reportCount: 94,
  ),
  ScamAlert(
    reference: 'ITP-2026-0116',
    category: ScamAlertCategory.eWalletOrBank,
    status: ScamAlertStatus.underReview,
    title: 'Unauthorized e-wallet transfer',
    summary:
        'Account takeover attempts targeting instant transfer reference '
        'details.',
    postedLabel: 'Nov 16, 2026',
    reportCount: 61,
  ),
  ScamAlert(
    reference: 'ITP-2026-0108',
    category: ScamAlertCategory.textOrCall,
    status: ScamAlertStatus.resolved,
    title: 'Impersonation call & OTP prompt',
    summary:
        'Callers pose as bank or agency support asking for one-time codes.',
    postedLabel: 'Nov 14, 2026',
    reportCount: 37,
  ),
];
