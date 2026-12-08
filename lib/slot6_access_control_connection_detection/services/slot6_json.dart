import '../../shared/models/report_status.dart';
import '../../shared/utils/ph_phone.dart';
import '../models/access_log_entry.dart';
import '../models/access_permission.dart';
import '../models/case_report.dart';
import '../models/comparison_field.dart';
import '../models/comparison_verdict.dart';
import '../models/evidence_access.dart';
import '../models/evidence_item.dart';
import '../models/evidence_record.dart';
import '../models/incident_case.dart';
import '../models/link_check.dart';
import '../models/match_confidence.dart';
import '../models/report_access.dart';
import '../models/reporter_view.dart';
import '../models/related_suggestion.dart';
import '../models/report_comparison.dart';

/// Turns the Slot 6 backend's JSON into the app's models.
///
/// Pure functions, so they can be tested without a network. A value the
/// backend hides (another city's title or reporter) is null in the JSON and
/// becomes a plain label here.
abstract final class Slot6Json {
  static const String _hidden = 'Not shown';

  static String _text(Object? v) => v is String ? v : '';

  static DateTime _date(Object? v) =>
      DateTime.tryParse(_text(v))?.toLocal() ??
      DateTime.fromMillisecondsSinceEpoch(0);

  static String dateLabel(Object? v) {
    final DateTime d = _date(v);
    return '${CaseReport.months[d.month - 1]} ${d.day}';
  }

  static Map<String, dynamic> _map(Object? v) =>
      v is Map ? v.cast<String, dynamic>() : const <String, dynamic>{};

  /// GET /reports/:ref/related -> the report being checked.
  static LinkCheck linkCheck(Map<String, dynamic> j) {
    final Map<String, dynamic> r = _map(j['report']);
    final String title = _text(r['title']);
    return LinkCheck(
      reference: _text(r['reference_no']),
      title: title.isNotEmpty ? title : _text(r['category']),
      signals: const ['Same contact number'],
    );
  }

  /// GET /reports/:ref/related -> suggestions. Only contact numbers are
  /// matched, so every suggestion is High.
  static List<RelatedSuggestion> suggestions(Map<String, dynamic> j) {
    return [
      for (final Object? e in (j['suggestions'] as List? ?? const []))
        if (e is Map<String, dynamic>) _suggestion(e),
    ];
  }

  static RelatedSuggestion _suggestion(Map<String, dynamic> e) {
    final bool sameCity = e['same_city'] == true;
    final String title = _text(e['title']);
    final String category = _text(e['category']);
    final String city = _text(e['city']);
    return RelatedSuggestion(
      reference: _text(e['reference_no']),
      title: sameCity && title.isNotEmpty
          ? title
          : [category, city].where((s) => s.isNotEmpty).join(' · '),
      dateLabel: dateLabel(e['incident_at']),
      confidence: MatchConfidence.high,
      matchReasons: [
        'Same contact number',
        if (!sameCity && city.isNotEmpty) 'Handled in $city',
      ],
    );
  }

  /// GET /reports/:ref/compare/:match.
  static ReportComparison comparison(Map<String, dynamic> j) {
    final Map<String, dynamic> a = _map(j['examined']);
    final Map<String, dynamic> b = _map(j['suggested']);
    final Map<String, dynamic> basis = _map(j['basis']);
    final Map<String, dynamic> link = _map(j['link']);
    final String state = _text(link['state']);
    // Stored as digits; shown as 0917 123 4567, like everywhere else.
    final String contact = PhPhone.format(_text(basis['value']));

    final DateTime da = _date(a['incident_at']);
    final DateTime db = _date(b['incident_at']);
    final int days = da.difference(db).inDays.abs();

    final bool hidden = b['reporter_hidden'] == true;
    final String reporterA = _text(a['reporter']);
    final String reporterB = hidden ? _hidden : _text(b['reporter']);

    return ReportComparison(
      thisReference: _text(a['reference_no']),
      matchReference: _text(b['reference_no']),
      confidence: MatchConfidence.high,
      caseNumber: state == 'existing_case' ? _text(link['case_no']) : null,
      isLinkable: state == 'existing_case' || state == 'new_case',
      fields: [
        ComparisonField(
          label: 'Contact number',
          verdict: ComparisonVerdict.match,
          thisValue: contact,
          matchValue: contact,
        ),
        _same('Category', _text(a['category']), _text(b['category'])),
        ComparisonField(
          label: 'Date',
          verdict: days == 0
              ? ComparisonVerdict.match
              : days <= 7
              ? ComparisonVerdict.close
              : ComparisonVerdict.different,
          detail: days == 0 ? null : (days == 1 ? '1 day' : '$days days'),
          thisValue: dateLabel(a['incident_at']),
          matchValue: dateLabel(b['incident_at']),
        ),
        _same('City', _text(a['city']), _text(b['city'])),
        _same(
          'Status',
          _text(a['status']),
          _text(b['status']),
          show: _statusLabel,
        ),
        ComparisonField(
          label: 'Reporter',
          verdict: hidden
              ? ComparisonVerdict.partial
              : reporterA == reporterB && reporterA.isNotEmpty
              ? ComparisonVerdict.match
              : ComparisonVerdict.different,
          thisValue: reporterA.isEmpty ? _hidden : reporterA,
          matchValue: reporterB.isEmpty ? _hidden : reporterB,
        ),
      ],
    );
  }

  /// "under_review" -> "Under review".
  static String _statusLabel(String status) {
    final String words = status.replaceAll('_', ' ');
    return words.isEmpty ? words : words[0].toUpperCase() + words.substring(1);
  }

  static ComparisonField _same(
    String label,
    String a,
    String b, {
    String Function(String)? show,
  }) => ComparisonField(
    label: label,
    verdict: a == b ? ComparisonVerdict.match : ComparisonVerdict.different,
    thisValue: show == null ? a : show(a),
    matchValue: show == null ? b : show(b),
  );

  /// GET /cases/:caseNo and the added case from POST /cases/:caseNo/reports.
  static IncidentCase incidentCase(Map<String, dynamic> j) {
    final Map<String, dynamic> shared = _map(j['shared']);
    return IncidentCase(
      caseNumber: _text(j['case_no']),
      title: _text(j['title']),
      statusLabel: _text(j['status']),
      assignedOfficers: [
        for (final Object? o in (j['assignees'] as List? ?? const []))
          if (o is String && o.isNotEmpty) o,
      ],
      reports: [
        for (final Object? e in (j['reports'] as List? ?? const []))
          if (e is Map<String, dynamic>) _caseReport(e),
      ],
      sharedIdentifiers: [
        for (final String key in ['contact_number', 'suspect_name'])
          if (_text(shared[key]).isNotEmpty) _text(shared[key]),
      ],
    );
  }

  static CaseReport _caseReport(Map<String, dynamic> e) {
    final String title = _text(e['title']);
    final String reporter = _text(e['reporter']);
    final bool isOriginal = e['is_original'] == true;
    return CaseReport(
      reference: _text(e['reference_no']),
      title: title.isNotEmpty
          ? title
          : [
              _text(e['category']),
              _text(e['city']),
            ].where((s) => s.isNotEmpty).join(' · '),
      date: _date(e['incident_at']),
      reporterName: reporter.isNotEmpty ? reporter : _hidden,
      isOriginal: isOriginal,
      confidence: isOriginal ? null : MatchConfidence.high,
    );
  }

  /// Evidence list, the officers' switches and the access log of one report.
  ///
  /// [files] is GET /reports/:id/evidence, [access] is
  /// GET /reports/:id/evidence-access and [log] is
  /// GET /reports/:ref/access-log. The reporter and the Admins cannot be
  /// switched off, so they are fixed rows.
  static EvidenceAccess evidenceAccess({
    required String reference,
    required String title,
    required Map<String, dynamic> files,
    required Map<String, dynamic> access,
    required Map<String, dynamic> log,
  }) {
    return EvidenceAccess(
      reportReference: reference,
      reportTitle: title,
      files: [
        for (final Object? e in (files['files'] as List? ?? const []))
          if (e is Map<String, dynamic>)
            EvidenceRecord(
              fileName: _text(e['file_name']),
              kind: _text(e['file_type']).toUpperCase() == 'PDF'
                  ? EvidenceKind.document
                  : EvidenceKind.image,
              sizeBytes: e['file_size_bytes'] is num
                  ? (e['file_size_bytes'] as num).toInt()
                  : 0,
              storageKey: _text(e['storage_key']).isEmpty
                  ? null
                  : _text(e['storage_key']),
            ),
      ],
      permissions: [
        const AccessPermission(
          id: 'reporter',
          role: AccessRole.reporter,
          name: 'Reporter',
          scope: 'Own report only',
          canOpen: true,
          isFixed: true,
        ),
        for (final Object? o in (access['officers'] as List? ?? const []))
          if (o is Map<String, dynamic> && _text(o['officer_id']).isNotEmpty)
            AccessPermission(
              id: _text(o['officer_id']),
              role: AccessRole.officer,
              name: _text(o['name']).isEmpty ? 'Officer' : _text(o['name']),
              scope: 'Officer · same city',
              canOpen: o['can_open'] != false,
              isFixed: false,
            ),
        const AccessPermission(
          id: 'admins',
          role: AccessRole.admin,
          name: 'Admins',
          scope: 'All reports',
          canOpen: true,
          isFixed: true,
        ),
      ],
      log: [
        for (final Object? e in (log['entries'] as List? ?? const []))
          if (e is Map<String, dynamic>)
            AccessLogEntry(
              actor: _text(e['subtitle']),
              action: switch (_text(e['kind'])) {
                'opened' => AccessAction.openedFile,
                'blocked' => AccessAction.blocked,
                _ => AccessAction.viewedReport,
              },
              at: _date(e['created_at']),
              text: _text(e['message']).isEmpty ? null : _text(e['message']),
            ),
      ],
    );
  }

  /// GET /reports/:ref/view -> Report Access (Figma 6.7 / 6.8). A report of
  /// another city is the limited view: no reporter, so it is shown as hidden.
  static ReportAccess? reportAccess(Map<String, dynamic> j) {
    final Object? raw = j['report'];
    if (raw is! Map<String, dynamic>) return null;
    final ReportStatus? status = ReportStatus.fromApi(_text(raw['status']));
    if (status == null) return null;
    final bool limited = j['scope'] == 'limited';
    final List<EvidenceItem> evidence = [
      for (final Object? e in (j['evidence'] as List? ?? const []))
        if (e is Map<String, dynamic>)
          EvidenceItem(
            fileName: _text(e['file_name']),
            shortLabel: _text(e['file_name']).replaceFirst(
              RegExp(r'\.[^.]+$'),
              '',
            ),
            kind: _text(e['file_type']).toUpperCase() == 'PDF'
                ? EvidenceKind.document
                : EvidenceKind.image,
            storageKey: _text(e['storage_key']).isEmpty
                ? null
                : _text(e['storage_key']),
          ),
    ];
    return ReportAccess(
      reference: _text(raw['reference_no']),
      title: _text(raw['title']),
      date: _date(raw['date']),
      status: status,
      account: _text(raw['account']),
      description: _text(raw['description']),
      reporter: limited
          ? const HiddenReporter()
          : VisibleReporter(
              name: _text(raw['reporter_name']),
              phone: _text(raw['reporter_phone']),
            ),
      fileCount: (raw['file_count'] as num?)?.toInt() ?? evidence.length,
      evidence: evidence,
    );
  }
}
