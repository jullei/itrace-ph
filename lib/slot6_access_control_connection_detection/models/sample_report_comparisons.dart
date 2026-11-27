import 'comparison_field.dart';
import 'comparison_verdict.dart';
import 'match_confidence.dart';
import 'report_comparison.dart';

// STATIC SAMPLE DATA copied from Figma 6.2, for frontend demonstration only.
// No reports are really compared. Figma has comparison data only for
// ITP-2026-0098; the other suggestions open a placeholder.

/// SAMPLE comparisons, by the suggested match's reference.
const Map<String, ReportComparison> sampleReportComparisons = {
  'ITP-2026-0098': ReportComparison(
    thisReference: 'ITP-2026-0131',
    matchReference: 'ITP-2026-0098',
    confidence: MatchConfidence.high,
    // Figma 6.3: "ITP-2026-0098 is already in CASE-021."
    caseNumber: 'CASE-021',
    fields: [
      ComparisonField(
        label: 'Name',
        verdict: ComparisonVerdict.partial,
        thisValue: '“Kuya Jun”',
        matchValue: '“Jun”',
      ),
      ComparisonField(
        label: 'Account',
        verdict: ComparisonVerdict.match,
        thisValue: '@fastloan.ph',
        matchValue: '@fastloan.ph',
      ),
      ComparisonField(
        label: 'Link',
        verdict: ComparisonVerdict.match,
        thisValue: 'fastloan-ph.example',
        matchValue: 'fastloan-ph.example',
      ),
      ComparisonField(
        label: 'Date',
        verdict: ComparisonVerdict.close,
        detail: '2 days',
        thisValue: 'Nov 12, 2026',
        matchValue: 'Nov 10, 2026',
      ),
      ComparisonField(
        label: 'Amount',
        verdict: ComparisonVerdict.different,
        thisValue: '₱1,500',
        matchValue: '₱2,000',
      ),
      ComparisonField(
        label: 'Description',
        verdict: ComparisonVerdict.similar,
        thisValue: 'Loan offer, fee asked before release.',
        matchValue: 'Loan approved, “insurance fee” first, then blocked.',
      ),
    ],
  ),
};
