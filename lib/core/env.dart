/// Build-time configuration. Supply Supabase credentials with --dart-define so
/// they never get committed:
///
///   flutter run \
///     --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///     --dart-define=SUPABASE_ANON_KEY=sb_publishable_xxx
///
/// SUPABASE_ANON_KEY accepts either the project's legacy `anon` key or the
/// newer `publishable` key from Settings -> API.
///
/// When unset, the app still launches in a local/offline mode (no cloud sync,
/// no leaderboard) so development can proceed before the Supabase project is
/// created.
library;

class Env {
  static const String supabaseUrl =
      String.fromEnvironment('SUPABASE_URL', defaultValue: '');
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: '');

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
