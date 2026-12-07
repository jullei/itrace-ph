// Test doubles for Slot 4. The app itself has no sample data: built
// without the Supabase settings, its Slot 4 screens show their connection
// error instead (see the NotConnected* sources in lib/).

import 'package:itraceph/shared/models/report_status.dart';
import 'package:itraceph/slot1_public_access/models/account.dart';
import 'package:itraceph/slot1_public_access/models/sample_accounts.dart';
import 'package:itraceph/slot1_public_access/services/account_service.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/models/admin_models.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/models/reporting_dashboard.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/models/reporting_profile.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/services/admin_source.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/services/password_change_service.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/services/reporting_dashboard_source.dart';
import 'package:itraceph/slot4_dashboards_reporting_guide_settings/services/reporting_profile_source.dart';

/// Gives every Slot 4 screen fresh test data. Call it in setUp.
void useSlot4Fakes() {
  reportingDashboardSource = FakeReportingDashboardSource();
  reportingProfileSource = FakeReportingProfileSource();
  passwordChangeService = FakePasswordChangeService();
  adminSource = FakeAdminSource();
}

/// The Figma 4.1 dashboard of the test Reporting User. Not a real person or
/// real reports.
///
/// The response deadline is counted from [now], so the banner always reads
/// as in Figma ("respond within 2 days").
ReportingDashboard sampleReportingDashboard(DateTime now) => ReportingDashboard(
  firstName: 'Gabrielle',
  surname: 'Lim',
  total: 5,
  needsMoreInformation: 1,
  resolved: 1,
  unreadNotifications: 1,
  actionNeeded: [
    ActionNeededReport(
      reportId: 'sample-report-0118',
      referenceNo: 'ITP-2026-0118',
      responseDeadline: now.add(const Duration(days: 2)),
    ),
  ],
  draft: DraftSummary(
    reportId: 'sample-draft-1',
    category: 'Online shopping scam',
    lastSaved: DateTime(2026, 11, 21, 18, 40),
  ),
  recent: RecentReport(
    reportId: 'sample-report-0118',
    title: 'GCash phishing link',
    referenceNo: 'ITP-2026-0118',
    updatedAt: DateTime(2026, 11, 26, 9, 15),
    status: ReportStatus.needsMoreInformation,
    category: 'Phishing / smishing',
  ),
);

/// The test Reporting User whose dashboard is [sampleReportingDashboard]
/// (one of Slot 1's sample accounts). Other accounts have no reports.
const String sampleReportingUserEmail = 'gabrielle.lim@gmail.com';

/// The test Reporting User of Figma 4.13 and 4.14. Not a real person; the
/// mobile number is invented.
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

/// Dashboards for the tests. The test Reporting User ([sampleReportingUserEmail])
/// gets the Figma 4.1 dashboard; every other account (for example one just
/// registered) has no reports. The name is the one saved through
/// [FakeReportingProfileSource], if any.
class FakeReportingDashboardSource implements ReportingDashboardSource {
  FakeReportingDashboardSource({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  @override
  Future<ReportingDashboard> load(AccountProfile? profile) async {
    final String email = profile?.email.trim().toLowerCase() ?? '';
    final ReportingDashboard dashboard;
    if (profile == null || email == sampleReportingUserEmail) {
      dashboard = sampleReportingDashboard(_clock());
    } else {
      final List<String> words = profile.name.trim().split(RegExp(r'\s+'));
      dashboard = ReportingDashboard(
        firstName: words.first,
        surname: words.length > 1 ? words.last : '',
      );
    }
    final bool isSample = profile == null || email == sampleReportingUserEmail;
    // A name saved in Personal Information shows at once (Final Paper
    // 2.3.4.3), as it does with the backend.
    final ReportingProfileSource profiles = reportingProfileSource;
    final ReportingProfile? saved = profiles is FakeReportingProfileSource
        ? profiles.savedProfile(isSample ? sampleReportingUserEmail : email)
        : null;
    return saved == null
        ? dashboard
        : dashboard.withName(saved.details.firstName, saved.details.surname);
  }
}

/// Profiles for the tests. The test Reporting User gets the Figma 4.13
/// profile; other accounts get what the log in knows (their name and city).
/// Saved changes last until the test ends.
class FakeReportingProfileSource implements ReportingProfileSource {
  final Map<String, ReportingProfile> _saved = {};

  static String _key(String email) => email.trim().toLowerCase();

  /// The profile saved for [email] while the app runs, or null when it was
  /// never changed. [FakeReportingDashboardSource] shows the saved name.
  ReportingProfile? savedProfile(String email) => _saved[_key(email)];

  @override
  Future<ReportingProfile> load(AccountProfile? account) async {
    final String key = _key(account?.email ?? sampleReportingUserEmail);
    final ReportingProfile? saved = _saved[key];
    if (saved != null) return saved;
    if (account == null || key == sampleReportingUserEmail) {
      return sampleReportingProfile();
    }
    final List<String> words = account.name.trim().split(RegExp(r'\s+'));
    return ReportingProfile(
      details: PersonalInformation(
        firstName: words.first,
        surname: words.length > 1 ? words.last : '',
        city: account.city ?? '',
        birthdate: null,
        sex: '',
      ),
      email: account.email,
      role: account.role,
    );
  }

  @override
  Future<ReportingProfile> savePersonalInformation(
    ReportingProfile current,
    PersonalInformation details,
  ) async => _keep(current.copyWith(details: details));

  @override
  Future<ReportingProfile> setNotifications(
    ReportingProfile current, {
    bool? push,
    bool? email,
  }) async => _keep(
    (_saved[_key(current.email)] ?? current).copyWith(
      pushNotifications: push,
      emailNotifications: email,
    ),
  );

  ReportingProfile _keep(ReportingProfile profile) =>
      _saved[_key(profile.email)] = profile;
}

/// Change Password for the tests, on Slot 1's sample account service: the
/// code is the sample code, and the new password works at the next log in.
/// Remembers the passwords set during the test, so they cannot be used
/// again.
class FakePasswordChangeService implements PasswordChangeService {
  FakePasswordChangeService({this._accounts});

  final AccountService? _accounts;
  final Map<String, Set<String>> _used = {
    for (final account in sampleAccounts) account.email: {account.password},
  };

  /// The app's account service at the time of the call (tests replace it).
  AccountService get _service => _accounts ?? accountService;

  static String _key(String email) => email.trim().toLowerCase();

  @override
  Future<CodeRequest> sendCode(String email) =>
      _service.sendPasswordResetCode(email);

  @override
  Future<bool> verifyCode(String email, String code) =>
      _service.verifyPasswordResetCode(email, code);

  @override
  Future<void> changePassword(String email, String newPassword) async {
    final Set<String> used = _used.putIfAbsent(_key(email), () => {});
    if (used.contains(newPassword)) throw const PasswordUsedBefore();
    await _service.updatePassword(email, newPassword);
    used.add(newPassword);
  }
}

/// Admin data in memory for the tests. Changes last until the test ends.
/// Names and emails are made up (example.com).
class FakeAdminSource implements AdminSource {
  FakeAdminSource() {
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
          screeningId: 'test-screening-1',
          reportId: 'test-report-124',
          referenceNo: 'ITP-2026-0124',
          title: 'Paid ₱4,800 via e-wallet for a pre-loved camera.…',
          category: 'Online shopping scam',
          city: 'Quezon City',
          officerName: 'J. Reyes',
          screenedAt: now.subtract(const Duration(days: 3)),
        ),
        ScreeningItem(
          screeningId: 'test-screening-2',
          reportId: 'test-report-129',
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
          storageKey: 'test/chat.png',
        ),
        EvidenceFile(
          evidenceId: 'e2',
          fileName: 'Payment_receipt.jpg',
          fileType: 'JPG',
          sizeBytes: 1258291,
          storageKey: 'test/receipt.jpg',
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
