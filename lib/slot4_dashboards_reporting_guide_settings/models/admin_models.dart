/// What the Admin screens show (Final Paper 2.3.4.4, Figma 4.23–4.43).
///
/// The JSON comes from the Admin functions in Supabase
/// (supabase/migrations/20261207210000_admin_screens.sql).
library;

/// Initials for an avatar: "M. Santos" gives "MS", "Gabrielle Lim" "GL".
String initialsOf(String name) {
  final List<String> words = name
      .split(RegExp(r'\s+'))
      .map((w) => w.replaceAll(RegExp(r'[^A-Za-zÀ-ÿ]'), ''))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isEmpty) return '?';
  final String first = words.first[0];
  final String last = words.length > 1 ? words.last[0] : '';
  return (first + last).toUpperCase();
}

/// "09185550142" as "+63 918 555 0142"; other text is shown as it is.
String mobileLabel(String? number) {
  final String digits = (number ?? '').replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.length != 11 || !digits.startsWith('0')) return number ?? '';
  return '+63 ${digits.substring(1, 4)} ${digits.substring(4, 7)} '
      '${digits.substring(7)}';
}

String _text(Object? value) => value is String ? value : '';
String? _textOrNull(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : null;
DateTime? _time(Object? value) =>
    value is String ? DateTime.tryParse(value)?.toLocal() : null;
int _int(Object? value) => switch (value) {
  final int number => number,
  final num number => number.toInt(),
  final String text => int.tryParse(text) ?? 0,
  _ => 0,
};

/// The signed-in Admin (Figma 4.42).
class AdminAccount {
  const AdminAccount({required this.name, required this.email});

  factory AdminAccount.fromJson(Map<String, dynamic> json) => AdminAccount(
    name: _text(json['name']),
    email: _text(json['email']),
  );

  final String name;
  final String email;

  String get initials => initialsOf(name);

  /// "Admin M. Santos".
  String get title => name.isEmpty ? 'Admin' : 'Admin $name';
}

/// The four numbers on the Admin Dashboard (Figma 4.23).
class AdminCounts {
  const AdminCounts({
    required this.pendingScreenings,
    required this.authorizedOfficers,
    required this.activeUsers,
    required this.suspendedUsers,
  });

  final int pendingScreenings;
  final int authorizedOfficers;
  final int activeUsers;
  final int suspendedUsers;
}

/// Admin Dashboard (Figma 4.23, 4.24).
class AdminDashboard {
  const AdminDashboard({
    required this.account,
    required this.counts,
    this.oldest,
  });

  factory AdminDashboard.fromJson(Map<String, dynamic> json) {
    final Object? oldest = json['oldest'];
    return AdminDashboard(
      account: AdminAccount.fromJson(json),
      counts: AdminCounts(
        pendingScreenings: _int(json['pending_screenings']),
        authorizedOfficers: _int(json['authorized_officers']),
        activeUsers: _int(json['active_users']),
        suspendedUsers: _int(json['suspended_users']),
      ),
      oldest: oldest is Map<String, dynamic>
          ? ScreeningItem.fromJson(oldest)
          : null,
    );
  }

  final AdminAccount account;
  final AdminCounts counts;

  /// The report waiting longest for final review; null when none waits.
  final ScreeningItem? oldest;
}

/// A report waiting for second screening (Figma 4.26).
class ScreeningItem {
  const ScreeningItem({
    required this.screeningId,
    required this.reportId,
    required this.referenceNo,
    required this.title,
    required this.category,
    required this.city,
    required this.officerName,
    required this.screenedAt,
  });

  factory ScreeningItem.fromJson(Map<String, dynamic> json) => ScreeningItem(
    screeningId: _text(json['screening_id']),
    reportId: _text(json['report_id']),
    referenceNo: _text(json['reference_no']),
    title: _text(json['title']),
    category: _text(json['category']),
    city: _text(json['city']),
    officerName: _text(json['officer_name']),
    screenedAt: _time(json['screened_at']) ?? DateTime.now(),
  );

  final String screeningId;
  final String reportId;
  final String referenceNo;
  final String title;
  final String category;
  final String city;
  final String officerName;

  /// When the officer completed the five checks.
  final DateTime screenedAt;

  /// "Officer J. Reyes".
  String get officerLabel => 'Officer $officerName';
}

/// An evidence file of a report (PNG, JPG or PDF, at most 10 MB).
class EvidenceFile {
  const EvidenceFile({
    required this.evidenceId,
    required this.fileName,
    required this.fileType,
    required this.sizeBytes,
    required this.storageKey,
  });

  factory EvidenceFile.fromJson(Map<String, dynamic> json) => EvidenceFile(
    evidenceId: _text(json['evidence_id']),
    fileName: _text(json['file_name']),
    fileType: _text(json['file_type']).toUpperCase(),
    sizeBytes: _int(json['file_size_bytes']),
    storageKey: _text(json['storage_key']),
  );

  final String evidenceId;
  final String fileName;
  final String fileType;
  final int sizeBytes;

  /// Where the file is kept in Supabase Storage (bucket "evidence").
  final String storageKey;

  bool get isImage => fileType == 'PNG' || fileType == 'JPG';

  /// "1.2 MB" or "340 KB".
  String get sizeLabel {
    if (sizeBytes >= 1024 * 1024) {
      return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(sizeBytes / 1024).ceil()} KB';
  }
}

/// The five checks of the officer's first screening, in order.
const List<String> firstScreeningChecks = [
  'Submitted information reviewed',
  'Evidence examined',
  'Details are complete',
  'Incident is legitimate',
  'Report is relevant and valid',
];

/// Screening Details (Figma 4.28).
class ScreeningDetails {
  const ScreeningDetails({
    required this.item,
    required this.description,
    required this.incidentAt,
    required this.checks,
    required this.reporterName,
    required this.reporterCity,
    required this.evidence,
  });

  factory ScreeningDetails.fromJson(Map<String, dynamic> json) {
    final Object? checks = json['checks'];
    final Object? evidence = json['evidence'];
    return ScreeningDetails(
      item: ScreeningItem.fromJson(json),
      description: _text(json['description']),
      incidentAt: _time(json['incident_at']),
      checks: checks is List
          ? [for (final Object? c in checks) c == true]
          : const [],
      reporterName: _text(json['reporter_name']),
      reporterCity: _text(json['reporter_city']),
      evidence: evidence is List
          ? [
              for (final Object? e in evidence)
                if (e is Map<String, dynamic>) EvidenceFile.fromJson(e),
            ]
          : const [],
    );
  }

  final ScreeningItem item;
  final String description;
  final DateTime? incidentAt;

  /// One value per [firstScreeningChecks].
  final List<bool> checks;

  /// The Reporting User's name and city only: contact details are not shown
  /// (Final Paper 2.3.4.4.2).
  final String reporterName;
  final String reporterCity;
  final List<EvidenceFile> evidence;

  int get checksPassed => checks.where((c) => c).length;
}

/// The saved decision of a second screening (Figma 4.33).
class ScreeningDecision {
  const ScreeningDecision({
    required this.referenceNo,
    required this.reporterName,
    required this.officerName,
    required this.isApproved,
  });

  factory ScreeningDecision.fromJson(Map<String, dynamic> json) =>
      ScreeningDecision(
        referenceNo: _text(json['reference_no']),
        reporterName: _text(json['reporter_name']),
        officerName: _text(json['officer_name']),
        isApproved: json['decision'] == 'approved',
      );

  final String referenceNo;
  final String reporterName;
  final String officerName;
  final bool isApproved;
}

enum ManagedRole {
  reportingUser('Reporting User'),
  authorizedOfficer('Authorized Officer');

  const ManagedRole(this.label);

  final String label;
}

/// A Reporting User or Authorized Officer in User Management (Figma 4.34).
class ManagedUser {
  const ManagedUser({
    required this.userId,
    required this.role,
    required this.name,
    required this.email,
    required this.contactNumber,
    required this.city,
    required this.isSuspended,
    required this.joinedAt,
    required this.reportsFiled,
    this.suspensionReason,
    this.suspendedAt,
  });

  factory ManagedUser.fromJson(Map<String, dynamic> json) => ManagedUser(
    userId: _text(json['user_id']),
    role: json['role'] == 'authorized_officer'
        ? ManagedRole.authorizedOfficer
        : ManagedRole.reportingUser,
    name: _text(json['name']),
    email: _text(json['email']),
    contactNumber: _text(json['contact_number']),
    city: _text(json['city']),
    isSuspended: json['status'] == 'suspended',
    joinedAt: _time(json['joined_at']),
    reportsFiled: _int(json['reports_filed']),
    suspensionReason: _textOrNull(json['suspension_reason']),
    suspendedAt: _time(json['suspended_at']),
  );

  final String userId;
  final ManagedRole role;
  final String name;
  final String email;
  final String contactNumber;
  final String city;
  final bool isSuspended;
  final DateTime? joinedAt;
  final int reportsFiled;
  final String? suspensionReason;
  final DateTime? suspendedAt;

  String get initials => initialsOf(name);
  String get mobile => mobileLabel(contactNumber);

  /// True when [query] (name or email) matches; an empty query matches all.
  bool matches(String query) {
    final String q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return name.toLowerCase().contains(q) || email.toLowerCase().contains(q);
  }
}

/// An Authorized Officer in Officer Accounts (Figma 4.39).
class OfficerAccount {
  const OfficerAccount({
    required this.userId,
    required this.name,
    required this.email,
    required this.contactNumber,
    required this.city,
    required this.isActive,
  });

  factory OfficerAccount.fromJson(Map<String, dynamic> json) => OfficerAccount(
    userId: _text(json['user_id']),
    name: _text(json['name']),
    email: _text(json['email']),
    contactNumber: _text(json['contact_number']),
    city: _text(json['city']),
    isActive: json['status'] != 'suspended',
  );

  final String userId;
  final String name;
  final String email;
  final String contactNumber;
  final String city;
  final bool isActive;

  String get initials => initialsOf(name);
}

/// The Add Officer form (Figma 4.40). The role is always Authorized
/// Officer.
class NewOfficer {
  const NewOfficer({
    required this.fullName,
    required this.email,
    required this.contactNumber,
    required this.city,
  });

  final String fullName;
  final String email;

  /// Digits only, for example 09170000000.
  final String contactNumber;
  final String city;
}

/// The created officer, and whether the set-password email went out.
class AddedOfficer {
  const AddedOfficer({required this.officer, required this.isEmailSent});

  final OfficerAccount officer;
  final bool isEmailSent;
}
