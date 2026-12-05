/// Settings passed in at build time with --dart-define-from-file=env.json.
/// Nothing secret lives in the code or the repo.
class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// The hosted web app. Wallet top-ups and power purchases go through its /api functions,
  /// because they need server-side keys (Paystack, VTpass, Supabase service role).
  static const apiBase = String.fromEnvironment('API_BASE', defaultValue: 'https://gatewise-snowy.vercel.app');

  static bool get ready => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
