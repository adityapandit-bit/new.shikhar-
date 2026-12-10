/// Public browser configuration. The publishable key is safe to ship in the
/// client; all privileged access is constrained by Supabase RLS. Service-role
/// and OpenAI secrets must never be added to this file.
class SupabaseConfig {
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://kmmufcxsyxvucfnyaril.supabase.co',
  );

  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_4_f3n0Nztr5zZu1Um-HiCQ_luggDUEh',
  );
}
