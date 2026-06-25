import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'core/services/env_service.dart';
import 'core/services/supabase_service.dart';
import 'core/services/storage_service.dart';
import 'core/services/voice_service.dart';
import 'core/services/providers.dart';
import 'core/services/router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Load environment variables from .env file
  await EnvService.initialize();
  
  // Initialize services in order
  final storage = StorageService();
  await storage.initialize();

  final supabase = SupabaseService();
  await supabase.initialize();

  final voice = VoiceService();
  await voice.initialize();

  runApp(
    const ProviderScope(
      child: LearnFlowApp(),
    ),
  );
}

class LearnFlowApp extends ConsumerWidget {
  const LearnFlowApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final isDark = ref.watch(storageServiceProvider).isDarkMode;

    return MaterialApp.router(
      title: 'LearnFlow AI',
      debugShowCheckedModeBanner: false,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      routerConfig: router,
    );
  }
}
