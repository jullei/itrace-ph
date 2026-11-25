import 'scam_alert.dart';

/// SAMPLE DATA copied from Figma. These are not real or live reports.
const List<ScamAlert> sampleScamAlerts = [
  ScamAlert(
    reference: 'ITP-2026-0120',
    category: 'Phishing or fake link',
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
    category: 'Online selling scam',
    status: ScamAlertStatus.newReport,
    title: 'Online selling scam',
    summary:
        'Sellers cut contact right after buyers send e-wallet or bank '
        'transfers.',
    postedLabel: '12 min ago',
    reportCount: 94,
  ),
];
