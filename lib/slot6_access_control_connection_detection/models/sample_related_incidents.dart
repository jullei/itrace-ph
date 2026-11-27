import 'link_check.dart';
import 'match_confidence.dart';
import 'related_suggestion.dart';

// STATIC SAMPLE DATA copied from Figma 6.1, for frontend demonstration only.
// No reports are really compared: these suggestions are not real or live.
//
// ITP-2026-0131 is the same sample report as Incident Records' INC-00131.

/// SAMPLE report being checked.
const LinkCheck sampleLinkCheck = LinkCheck(
  reference: 'ITP-2026-0131',
  title: 'Fake loan app',
  signals: ['Same account', 'Same link', 'Nov 12'],
);

/// SAMPLE suggestions, in Figma's order.
const List<RelatedSuggestion> sampleRelatedSuggestions = [
  RelatedSuggestion(
    reference: 'ITP-2026-0098',
    title: 'Instant loan fee scam',
    dateLabel: 'Nov 10',
    confidence: MatchConfidence.high,
    matchReasons: ['Same account', 'Same link'],
  ),
  RelatedSuggestion(
    reference: 'ITP-2026-0071',
    title: 'Loan app “release fee”',
    dateLabel: 'Nov 3',
    confidence: MatchConfidence.medium,
    matchReasons: ['Same link'],
  ),
  RelatedSuggestion(
    reference: 'ITP-2026-0044',
    title: 'Fake lender text message',
    dateLabel: 'Oct 21',
    confidence: MatchConfidence.low,
    matchReasons: ['Similar name'],
  ),
];
