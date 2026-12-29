import 'package:flutter/foundation.dart' show kIsWeb;

abstract final class AppConfig {
  static const useMock = bool.fromEnvironment('USE_MOCK', defaultValue: false);
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://uaippbpvukclpyoycopl.supabase.co',
  );
  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_XS6v7jdRc7jg7SZ_UdK9EA_pB6nW3q7',
  );
  static const supabaseEnabled =
      supabaseUrl != '' && supabasePublishableKey != '';
  static const _authRedirectUrlOverride = String.fromEnvironment(
    'AUTH_REDIRECT_URL',
  );
  static String get authRedirectUrl {
    if (kIsWeb) {
      final webOverride = _authRedirectUrlOverride;
      if (webOverride.startsWith('http://') ||
          webOverride.startsWith('https://')) {
        return webOverride;
      }
      return Uri.base.origin;
    }

    return _authRedirectUrlOverride.isNotEmpty
        ? _authRedirectUrlOverride
        : 'medigraph://login-callback/';
  }

  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const graphApiBaseUrl = String.fromEnvironment('GRAPH_API_BASE_URL');
}
