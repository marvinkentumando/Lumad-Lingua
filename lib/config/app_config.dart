class AppConfig {
  static const String appName = 'Lumad Lingua';
  static const String version = '1.0.0';
  static const bool isMockBackend = bool.fromEnvironment(
    'IS_MOCK_BACKEND',
    defaultValue: false,
  );
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://ovdwgowtnlujnbcyldkk.supabase.co',
  );
  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im92ZHdna3d0bmx1am5iY3lsZGtrIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NDAxNjE2MzAsImV4cCI6MjA1NTczNzYzMH0.b6pIsR7A-kI0J2o2YJ1e5-r41_qgUv_8x0p4P06J-y0',
  );
}
