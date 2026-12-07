import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/admin_models.dart';
import 'admin_source.dart';

/// The Admin screens on Supabase: the Admin functions of
/// supabase/migrations/20261207210000_admin_screens.sql, called as
/// `POST /rest/v1/rpc/<function>` with the signed-in Admin's token, and
/// Supabase Storage for evidence files. See supabase/README.md, section 8.
class SupabaseAdminSource implements AdminSource {
  SupabaseAdminSource(
    this._client, {
    this._timeout = const Duration(seconds: 15),
  });

  final SupabaseClient _client;

  /// How long one call may take before the app says it cannot connect.
  final Duration _timeout;

  /// Evidence links stop working after five minutes.
  static const int _linkSeconds = 300;

  static const String _serverError =
      'Something went wrong on our side. Please try again.';

  @override
  Future<AdminAccount> account() async =>
      AdminAccount.fromJson(await _map('admin_account'));

  @override
  Future<AdminDashboard> dashboard() async =>
      AdminDashboard.fromJson(await _map('admin_dashboard'));

  @override
  Future<List<ScreeningItem>> screeningQueue() async => [
    for (final Map<String, dynamic> row in await _list(
      'admin_second_screening_queue',
    ))
      ScreeningItem.fromJson(row),
  ];

  @override
  Future<ScreeningDetails> screeningDetails(String screeningId) async =>
      ScreeningDetails.fromJson(
        await _map('admin_screening_details', {'p_screening_id': screeningId}),
      );

  @override
  Future<ScreeningDecision> approve(String screeningId) async =>
      ScreeningDecision.fromJson(
        await _map('admin_decide_screening', {
          'p_screening_id': screeningId,
          'p_decision': 'approved',
        }),
      );

  @override
  Future<ScreeningDecision> returnToOfficer(
    String screeningId, {
    required String reason,
    required String note,
  }) async => ScreeningDecision.fromJson(
    await _map('admin_decide_screening', {
      'p_screening_id': screeningId,
      'p_decision': 'returned',
      'p_reason': reason,
      'p_note': note,
    }),
  );

  @override
  Future<Uri> evidenceLink(EvidenceFile file) async {
    try {
      final String link = await _client.storage
          .from('evidence')
          .createSignedUrl(file.storageKey, _linkSeconds)
          .timeout(_timeout);
      return Uri.parse(link);
    } catch (error) {
      // Missing, damaged or not allowed: the same message (Figma 4.30).
      _report('Open evidence', error);
      throw const AdminFailure("This file can't be opened.");
    }
  }

  @override
  Future<List<ManagedUser>> users() async => [
    for (final Map<String, dynamic> row in await _list('admin_user_list'))
      ManagedUser.fromJson(row),
  ];

  @override
  Future<ManagedUser> suspend(
    String userId, {
    required String reason,
    String? details,
  }) async => ManagedUser.fromJson(
    await _map('admin_suspend_account', {
      'p_user_id': userId,
      'p_reason': reason,
      'p_details': details,
    }),
  );

  @override
  Future<ManagedUser> reactivate(String userId) async => ManagedUser.fromJson(
    await _map('admin_reactivate_account', {'p_user_id': userId}),
  );

  @override
  Future<List<OfficerAccount>> officers() async => [
    for (final Map<String, dynamic> row in await _list('admin_officer_list'))
      OfficerAccount.fromJson(row),
  ];

  /// Creates the officer, then asks Supabase Auth to email the officer a
  /// code to set a password (no temporary password, Final Paper 2.3.4.4.4).
  /// The account stays created if the email cannot be sent; the officer
  /// can then use Forgot password.
  @override
  Future<AddedOfficer> addOfficer(NewOfficer officer) async {
    final OfficerAccount added = OfficerAccount.fromJson(
      await _map('admin_add_officer', {
        'p_full_name': officer.fullName,
        'p_email': officer.email,
        'p_contact_number': officer.contactNumber,
        'p_city': officer.city,
      }),
    );
    bool isEmailSent = true;
    try {
      await _client.auth.resetPasswordForEmail(added.email).timeout(_timeout);
    } catch (error) {
      _report('Send set-password email', error);
      isEmailSent = false;
    }
    return AddedOfficer(officer: added, isEmailSent: isEmailSent);
  }

  Future<Map<String, dynamic>> _map(
    String function, [
    Map<String, dynamic>? params,
  ]) async {
    final Object? result = await _call(function, params);
    if (result is Map) return Map<String, dynamic>.from(result);
    _report(function, 'unexpected answer: $result');
    throw const AdminFailure(_serverError);
  }

  Future<List<Map<String, dynamic>>> _list(String function) async {
    final Object? result = await _call(function, null);
    if (result is List) {
      return [
        for (final Object? row in result)
          if (row is Map) Map<String, dynamic>.from(row),
      ];
    }
    _report(function, 'unexpected answer: $result');
    throw const AdminFailure(_serverError);
  }

  Future<Object?> _call(String function, Map<String, dynamic>? params) async {
    try {
      return await _client.rpc(function, params: params).timeout(_timeout);
    } on PostgrestException catch (error) {
      _report(function, error);
      switch (error.code) {
        // 28000: the 15-minute session ended. 42501: no active Admin is
        // signed in (also after the app restarts). PGRST301: bad token.
        case '28000' || '42501' || 'PGRST301':
          throw const AdminSessionExpired();
        case 'P0002':
          throw AdminNotFound(_sentence(error.message));
        case '23505':
          throw const AdminEmailTaken();
        case '23514':
          throw AdminFailure(_sentence(error.message));
        default:
          throw const AdminFailure(_serverError);
      }
    } on AuthException catch (error) {
      _report(function, error);
      throw const AdminSessionExpired();
    } catch (error) {
      _report(function, error);
      throw const AdminOffline();
    }
  }

  /// The server's message as a sentence: "Choose a reason" → "Choose a
  /// reason."
  static String _sentence(String message) {
    final String text = message.trim();
    if (text.isEmpty) return _serverError;
    return RegExp(r'[.!?]$').hasMatch(text) ? text : '$text.';
  }

  /// While running from `flutter run` (debug builds only), prints what went
  /// wrong. Never includes tokens or passwords.
  static void _report(String step, Object error) {
    if (kDebugMode) {
      debugPrint('[iTracePH admin] $step failed: ${error.runtimeType}: $error');
    }
  }
}
