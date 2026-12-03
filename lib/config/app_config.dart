class AppConfig {
  static const String appName = 'Lumad Lingua';
  static const String version = '1.0.0';
  static const bool isMockBackend = bool.fromEnvironment('IS_MOCK_BACKEND', defaultValue: false);
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL', defaultValue: 'https://ovdwgowtnlujnbcyldkk.supabase.co');
  static const String supabasePublishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY', defaultValue: 'sb_publishable_rMQ9kc8SVsba4_p-aPrOPg_3XDgAbR8');
}

