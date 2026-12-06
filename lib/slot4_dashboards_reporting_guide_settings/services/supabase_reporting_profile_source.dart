import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../slot1_public_access/models/account.dart';
import '../models/reporting_profile.dart';
import 'reporting_profile_source.dart';

/// Reads and saves the signed-in Reporting User's own account on Supabase
/// (supabase/README.md, section 7).
///
/// Reading uses the user's own rows, which the access rules already allow;
/// saving goes through the database functions, which apply the
/// registration rules and the 15-minute session.
class SupabaseReportingProfileSource implements ReportingProfileSource {
  SupabaseReportingProfileSource(
    this._client, {
    this._timeout = const Duration(seconds: 15),
  });

  final SupabaseClient _client;

  /// How long one call may take before the app says it cannot connect.
  final Duration _timeout;

  static const String _serverError =
      'Something went wrong on our side. Please try again.';

  @override
  Future<ReportingProfile> load(AccountProfile? account) async {
    final List<dynamic> rows = await _call('Load profile', () {
      return Future.wait<dynamic>([
        _client
            .from('users')
            .select(
              'email, contact_number, email_verified_at, role, '
              'push_notifications_enabled, email_notifications_enabled, '
              'cities(name)',
            )
            .maybeSingle(),
        _client
            .from('reporting_user_profiles')
            .select('first_name, middle_name, surname, birthdate, sex')
            .maybeSingle(),
      ]);
    });
    final Map<String, dynamic>? user = rows[0] as Map<String, dynamic>?;
    final Map<String, dynamic>? names = rows[1] as Map<String, dynamic>?;
    // No row: no active account is signed in any more.
    if (user == null || names == null) throw const ProfileSessionExpired();

    final Object? city = user['cities'];
    return ReportingProfile(
      details: _details(names, city is Map ? city['name'] as String? : null),
      email: (user['email'] as String?) ?? account?.email ?? '',
      contactNumber: (user['contact_number'] as String?) ?? '',
      isEmailVerified: user['email_verified_at'] != null,
      role: _role(user['role']),
      pushNotifications: user['push_notifications_enabled'] == true,
      emailNotifications: user['email_notifications_enabled'] == true,
    );
  }

  @override
  Future<ReportingProfile> savePersonalInformation(
    ReportingProfile current,
    PersonalInformation details,
  ) async {
    final DateTime? birth = details.birthdate;
    final dynamic saved = await _call(
      'Save personal information',
      () => _client.rpc(
        'reporting_user_update_profile',
        params: {
          'p_first_name': details.firstName,
          'p_middle_name': details.middleName,
          'p_surname': details.surname,
          'p_city': details.city,
          'p_birthdate': birth == null ? null : _date(birth),
          'p_sex': details.sex,
        },
      ),
    );
    if (saved is! Map) throw const ProfileFailure(_serverError);
    return current.copyWith(
      details: _details(
        Map<String, dynamic>.from(saved),
        saved['city'] as String?,
      ),
    );
  }

  @override
  Future<ReportingProfile> setNotifications(
    ReportingProfile current, {
    bool? push,
    bool? email,
  }) async {
    final dynamic saved = await _call(
      'Save notification preferences',
      () => _client.rpc(
        'account_set_notification_preferences',
        params: {'p_push': ?push, 'p_email': ?email},
      ),
    );
    if (saved is! Map) throw const ProfileFailure(_serverError);
    return current.copyWith(
      pushNotifications: saved['push_notifications'] == true,
      emailNotifications: saved['email_notifications'] == true,
    );
  }

  /// Runs [request] and turns its errors into the profile errors.
  Future<T> _call<T>(String step, Future<T> Function() request) async {
    try {
      return await request().timeout(_timeout);
    } on PostgrestException catch (error) {
      _report(step, error);
      // 28000: the 15-minute session ended. 42501: no active account is
      // signed in. PGRST301: the sign-in token expired.
      if (const {'28000', '42501', 'PGRST301'}.contains(error.code)) {
        throw const ProfileSessionExpired();
      }
      throw const ProfileFailure(_serverError);
    } on AuthException catch (error) {
      _report(step, error);
      throw const ProfileSessionExpired();
    } catch (error) {
      // Time-outs, no connection.
      _report(step, error);
      throw const ProfileOffline();
    }
  }

  static PersonalInformation _details(Map<String, dynamic> row, String? city) {
    return PersonalInformation(
      firstName: (row['first_name'] as String?) ?? '',
      middleName: (row['middle_name'] as String?) ?? '',
      surname: (row['surname'] as String?) ?? '',
      city: city ?? '',
      birthdate: DateTime.tryParse((row['birthdate'] as String?) ?? ''),
      sex: (row['sex'] as String?) ?? '',
    );
  }

  /// "1990-10-14".
  static String _date(DateTime date) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${date.year}-${two(date.month)}-${two(date.day)}';
  }

  static AccountRole _role(Object? value) => switch (value) {
    'authorized_officer' => AccountRole.authorizedOfficer,
    'admin' => AccountRole.admin,
    _ => AccountRole.reportingUser,
  };

  /// In debug builds only, prints what went wrong. Never the user's data.
  static void _report(String step, Object error) {
    if (kDebugMode) {
      debugPrint(
        '[iTracePH backend] $step failed: ${error.runtimeType}: $error',
      );
    }
  }
}
