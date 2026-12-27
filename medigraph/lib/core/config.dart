abstract final class AppConfig {
  static const useMock = bool.fromEnvironment('USE_MOCK', defaultValue: false);
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://sbbplsvkbfmyiwplzksl.supabase.co',
  );
  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_idtlUrOzFXJ4a-Wbk6WGtw_1WS3Fncm',
  );
  static const supabaseEnabled =
      supabaseUrl != '' && supabasePublishableKey != '';
  static const authRedirectUrl = String.fromEnvironment(
    'AUTH_REDIRECT_URL',
    defaultValue: 'medigraph://login-callback/',
  );
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const graphApiBaseUrl = String.fromEnvironment('GRAPH_API_BASE_URL');
}
