/// Where the backend is, given when the app is built or run:
///
///     flutter run --dart-define-from-file=env/supabase.json
///
/// env/supabase.json is not committed (see supabase/README.md). Without it
/// the app runs on the sample data, as the tests do.
abstract final class BackendConfig {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  /// The project's public key: the anon key or a publishable key
  /// (sb_publishable_...), given as SUPABASE_ANON_KEY. Supabase takes either
  /// as `publishableKey`. It is safe in the app: the database's access rules
  /// decide what it may read or change. Never put the service-role (secret)
  /// key here.
  static const String supabasePublicKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabasePublicKey.isNotEmpty;
}
