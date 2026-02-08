import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:prometheus_mobile_monitor/core/init/app_initializer.dart';
import 'package:prometheus_mobile_monitor/core/theme/app_theme.dart';
import 'package:prometheus_mobile_monitor/features/auth/presentation/providers/auth_provider.dart';
import 'package:prometheus_mobile_monitor/features/auth/presentation/providers/auth_state.dart';
import 'package:prometheus_mobile_monitor/features/auth/presentation/screens/auth_screen.dart';
import 'package:prometheus_mobile_monitor/features/metrics/presentation/screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Initialize the app (Hive, load settings, etc.)
  await AppInitializer.initialize();
  
  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'Prometheus Mobile Monitor',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      home: const AuthRouter(),
    );
  }
}

/// Router widget that determines which screen to show based on auth state
/// Validates: Requirements 1.5, 4.1
class AuthRouter extends ConsumerWidget {
  const AuthRouter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    
    // Show different screens based on authentication state
    if (authState is AuthAuthenticated) {
      // User is authenticated, show home screen
      return const HomeScreen();
    } else {
      // User is not authenticated, show auth screen
      return const AuthScreen();
    }
  }
}
