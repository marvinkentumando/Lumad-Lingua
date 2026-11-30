import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config/app_config.dart';
import 'config/routes.dart';
import 'config/theme.dart';
import 'firebase_options.dart';
import 'providers/theme_provider.dart';
import 'services/notification_service.dart';
import 'services/offline_sync_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize core backend services before rendering app to prevent provider initialization errors on Web
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialization error: $e');
  }

  try {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabasePublishableKey,
    );
  } catch (e) {
    debugPrint('Supabase initialization error: $e');
  }

  runApp(
    const ProviderScope(
      child: LumadLinguaApp(),
    ),
  );

  // Initialize secondary services asynchronously in the background
  _initBackgroundServicesAsync();
}

Future<void> _initBackgroundServicesAsync() async {
  try {
    await NotificationService().initialize();
  } catch (e) {
    debugPrint('NotificationService initialization warning: $e');
  }
  try {
    OfflineSyncService().initializeAutoSync();
  } catch (e) {
    debugPrint('OfflineSyncService initialization warning: $e');
  }
}

class LumadLinguaApp extends ConsumerWidget {
  const LumadLinguaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final isElderMode = ref.watch(elderModeProvider);

    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: appRouter,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(isElderMode ? 1.25 : 1.0),
          ),
          child: child!,
        );
      },
    );
  }
}
