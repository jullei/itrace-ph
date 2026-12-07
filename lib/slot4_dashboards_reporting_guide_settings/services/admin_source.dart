import '../models/admin_models.dart';

/// The session ended, or the person is not the signed-in Admin. The app
/// shows Session expired (Figma 4.43).
class AdminSessionExpired implements Exception {
  const AdminSessionExpired();
}

/// The server could not be reached.
class AdminOffline implements Exception {
  const AdminOffline();
}

/// The report or account is no longer there to act on, for example a report
/// already decided from another device.
class AdminNotFound implements Exception {
  const AdminNotFound(this.message);

  final String message;
}

/// Add Officer: the email already has an account (Figma 4.40).
class AdminEmailTaken implements Exception {
  const AdminEmailTaken();

  static const String message =
      'This email is already registered. Use another email.';
}

/// The server refused the request; [message] can be shown as it is.
class AdminFailure implements Exception {
  const AdminFailure(this.message);

  final String message;
}

/// Reasons for Suspend Account (Figma 4.35, 4.37). Details are required for
/// [otherSuspensionReason]. "User-requested account suspension" matches the
/// wording Slot 1 checks on Registration Restricted.
const String otherSuspensionReason =
    'Other confirmed policy or platform misuse';
const List<String> suspensionReasons = [
  'Confirmed dummy account',
  'Fraudulent report activity',
  'User-requested account suspension',
  otherSuspensionReason,
];

/// Reasons for Return to Officer (Figma 4.32). The note to the officer is
/// always required, so "Other" is explained there.
const List<String> returnReasons = ["Evidence doesn't support the claim", 'Other'];

/// Where the Admin screens read and save (Final Paper 2.3.4.4).
///
/// The Supabase version calls the Admin functions; every rule is checked
/// again on the server, so hiding a button is never the only protection.
abstract interface class AdminSource {
  Future<AdminAccount> account();
  Future<AdminDashboard> dashboard();
  Future<List<ScreeningItem>> screeningQueue();
  Future<ScreeningDetails> screeningDetails(String screeningId);
  Future<ScreeningDecision> approve(String screeningId);
  Future<ScreeningDecision> returnToOfficer(
    String screeningId, {
    required String reason,
    required String note,
  });

  /// A short-lived link that opens or downloads [file].
  Future<Uri> evidenceLink(EvidenceFile file);
  Future<List<ManagedUser>> users();
  Future<ManagedUser> suspend(
    String userId, {
    required String reason,
    String? details,
  });
  Future<ManagedUser> reactivate(String userId);
  Future<List<OfficerAccount>> officers();
  Future<AddedOfficer> addOfficer(NewOfficer officer);
}

/// Sample data in memory, for tests and for running the app without
/// Supabase. Changes last until the app closes. Names and emails are made
/// up (example.com).
class DemoAdminSource implements AdminSource {
  DemoAdminSource() {
    _reset();
  }

  final List<ScreeningItem> _queue = [];
  final List<ManagedUser> _users = [];
  final List<OfficerAccount> _officers = [];

  static const AdminAccount _admin = AdminAccount(
    name: 'M. Santos',
    email: 'm.santos@example.com',
  );

  void _reset() {
    final DateTime now = DateTime.now();
    _queue
      ..clear()
      ..addAll([
        ScreeningItem(
          screeningId: 'demo-screening-1',
          reportId: 'demo-report-124',
          referenceNo: 'ITP-2026-0124',
          title: 'Paid ₱4,800 via e-wallet for a pre-loved camera.…',
          category: 'Online shopping scam',
          city: 'Quezon City',
          officerName: 'J. Reyes',
          screenedAt: now.subtract(const Duration(days: 3)),
        ),
        ScreeningItem(
          screeningId: 'demo-screening-2',
          reportId: 'demo-report-129',
          referenceNo: 'ITP-2026-0129',
          title: 'GCash login link sent by SMS',
          category: 'Phishing / smishing',
          city: 'Makati City',
          officerName: 'R. Garcia',
          screenedAt: now.subtract(const Duration(days: 2)),
        ),
      ]);
    _users
      ..clear()
      ..addAll([
        _user('u1', 'Gabrielle Lim', 'gabrielle.lim@example.com', 'Quezon City'),
        _user('u2', 'Ana Cruz', 'ana.cruz@example.com', 'Makati City'),
        _user(
          'o1',
          'J. Reyes',
          'j.reyes@example.com',
          'Quezon City',
          role: ManagedRole.authorizedOfficer,
        ),
        ManagedUser(
          userId: 'u3',
          role: ManagedRole.reportingUser,
          name: 'Juan Dela Paz',
          email: 'jdp.acc01@example.com',
          contactNumber: '09170000103',
          city: 'Pasig City',
          isSuspended: true,
          joinedAt: DateTime(2026, 10, 1),
          reportsFiled: 0,
          suspensionReason: 'Confirmed dummy account',
          suspendedAt: DateTime(2026, 11, 20),
        ),
      ]);
    _officers
      ..clear()
      ..addAll(const [
        OfficerAccount(
          userId: 'o1',
          name: 'J. Reyes',
          email: 'j.reyes@example.com',
          contactNumber: '09170000001',
          city: 'Quezon City',
          isActive: true,
        ),
        OfficerAccount(
          userId: 'o2',
          name: 'R. Garcia',
          email: 'r.garcia@example.com',
          contactNumber: '09170000003',
          city: 'Makati City',
          isActive: true,
        ),
      ]);
  }

  static ManagedUser _user(
    String id,
    String name,
    String email,
    String city, {
    ManagedRole role = ManagedRole.reportingUser,
  }) => ManagedUser(
    userId: id,
    role: role,
    name: name,
    email: email,
    contactNumber: '09185550142',
    city: city,
    isSuspended: false,
    joinedAt: DateTime(2026, 10, 3),
    reportsFiled: role == ManagedRole.reportingUser ? 2 : 0,
  );

  @override
  Future<AdminAccount> account() async => _admin;

  @override
  Future<AdminDashboard> dashboard() async => AdminDashboard(
    account: _admin,
    counts: AdminCounts(
      pendingScreenings: _queue.length,
      authorizedOfficers: _officers.length,
      activeUsers: _users.where((u) => !u.isSuspended).length,
      suspendedUsers: _users.where((u) => u.isSuspended).length,
    ),
    oldest: _queue.isEmpty ? null : _queue.first,
  );

  @override
  Future<List<ScreeningItem>> screeningQueue() async => List.of(_queue);

  ScreeningItem _pending(String screeningId) {
    for (final ScreeningItem item in _queue) {
      if (item.screeningId == screeningId) return item;
    }
    throw const AdminNotFound(
      'This report is no longer waiting for second screening.',
    );
  }

  @override
  Future<ScreeningDetails> screeningDetails(String screeningId) async {
    final ScreeningItem item = _pending(screeningId);
    return ScreeningDetails(
      item: item,
      description:
          'Paid ₱4,800 via e-wallet for a pre-loved camera. The seller '
          'blocked me right after payment.',
      incidentAt: item.screenedAt.subtract(const Duration(days: 1)),
      checks: const [true, true, true, true, true],
      reporterName: 'Gabrielle Lim',
      reporterCity: item.city,
      evidence: const [
        EvidenceFile(
          evidenceId: 'e1',
          fileName: 'Chat_screenshot.png',
          fileType: 'PNG',
          sizeBytes: 820000,
          storageKey: 'demo/chat.png',
        ),
        EvidenceFile(
          evidenceId: 'e2',
          fileName: 'Payment_receipt.jpg',
          fileType: 'JPG',
          sizeBytes: 1258291,
          storageKey: 'demo/receipt.jpg',
        ),
      ],
    );
  }

  ScreeningDecision _decide(String screeningId, {required bool approve}) {
    final ScreeningItem item = _pending(screeningId);
    _queue.remove(item);
    return ScreeningDecision(
      referenceNo: item.referenceNo,
      reporterName: 'Gabrielle Lim',
      officerName: item.officerName,
      isApproved: approve,
    );
  }

  @override
  Future<ScreeningDecision> approve(String screeningId) async =>
      _decide(screeningId, approve: true);

  @override
  Future<ScreeningDecision> returnToOfficer(
    String screeningId, {
    required String reason,
    required String note,
  }) async {
    if (reason.trim().isEmpty) throw const AdminFailure('Choose a reason.');
    if (note.trim().isEmpty) {
      throw const AdminFailure('Write a note to the officer.');
    }
    return _decide(screeningId, approve: false);
  }

  /// Sample files are not stored anywhere, so they cannot be opened.
  @override
  Future<Uri> evidenceLink(EvidenceFile file) async =>
      throw const AdminFailure("This file can't be opened.");

  @override
  Future<List<ManagedUser>> users() async => List.of(_users);

  ManagedUser _replace(String userId, ManagedUser Function(ManagedUser) f) {
    final int i = _users.indexWhere((u) => u.userId == userId);
    if (i < 0) throw const AdminNotFound('This account cannot be managed.');
    return _users[i] = f(_users[i]);
  }

  static ManagedUser _withStatus(
    ManagedUser u, {
    required bool suspended,
    String? reason,
  }) => ManagedUser(
    userId: u.userId,
    role: u.role,
    name: u.name,
    email: u.email,
    contactNumber: u.contactNumber,
    city: u.city,
    isSuspended: suspended,
    joinedAt: u.joinedAt,
    reportsFiled: u.reportsFiled,
    suspensionReason: suspended ? reason : null,
    suspendedAt: suspended ? DateTime.now() : null,
  );

  @override
  Future<ManagedUser> suspend(
    String userId, {
    required String reason,
    String? details,
  }) async {
    if (reason == otherSuspensionReason && (details ?? '').trim().isEmpty) {
      throw const AdminFailure('Add details for this reason.');
    }
    return _replace(
      userId,
      (u) => _withStatus(u, suspended: true, reason: reason),
    );
  }

  @override
  Future<ManagedUser> reactivate(String userId) async =>
      _replace(userId, (u) => _withStatus(u, suspended: false));

  @override
  Future<List<OfficerAccount>> officers() async => List.of(_officers);

  @override
  Future<AddedOfficer> addOfficer(NewOfficer officer) async {
    final String email = officer.email.trim().toLowerCase();
    if (_officers.any((o) => o.email == email) ||
        _users.any((u) => u.email == email) ||
        email == _admin.email) {
      throw const AdminEmailTaken();
    }
    final OfficerAccount added = OfficerAccount(
      userId: 'new-${_officers.length + 1}',
      name: officer.fullName.trim(),
      email: email,
      contactNumber: officer.contactNumber,
      city: officer.city,
      isActive: true,
    );
    _officers.add(added);
    return AddedOfficer(officer: added, isEmailSent: true);
  }
}

/// The source the app uses. main.dart sets the Supabase version when the
/// app is built with the Supabase settings; tests replace it.
AdminSource adminSource = DemoAdminSource();
