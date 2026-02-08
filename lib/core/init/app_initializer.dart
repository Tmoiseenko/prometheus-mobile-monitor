import 'package:prometheus_mobile_monitor/core/storage/hive_service.dart';
import 'package:prometheus_mobile_monitor/core/utils/logger.dart';

/// AppInitializer handles all initialization tasks when the app starts
/// This includes:
/// - Initializing Hive storage
/// - Loading all saved settings
/// - Loading server and host lists
/// - Loading active host
/// - Checking authentication state
/// 
/// Validates: Requirements 9.5, 1.5, 4.1
class AppInitializer {
  /// Initialize the application
  /// This method should be called before runApp() in main.dart
  /// 
  /// Returns true if initialization was successful, false otherwise
  static Future<bool> initialize() async {
    try {
      AppLogger.info('Starting app initialization', tag: 'AppInitializer');
      
      // Step 1: Initialize Hive storage
      AppLogger.info('Initializing Hive storage', tag: 'AppInitializer');
      await HiveService.init();
      AppLogger.info('Hive storage initialized successfully', tag: 'AppInitializer');
      
      // Step 2: All other data loading will be handled by providers
      // when they are first accessed. This includes:
      // - AuthProvider will check authentication state
      // - ServerProvider will load servers
      // - HostProvider will load hosts and active host
      // This lazy loading approach is more efficient and follows
      // the Riverpod pattern
      
      AppLogger.info('App initialization completed successfully', tag: 'AppInitializer');
      return true;
    } catch (error, stackTrace) {
      AppLogger.critical(
        'Critical error during app initialization',
        error: error,
        stackTrace: stackTrace,
        tag: 'AppInitializer',
      );
      return false;
    }
  }
  
  /// Preload all settings and data
  /// This is an optional method that can be called to eagerly load
  /// all data instead of lazy loading through providers
  /// 
  /// This is useful for:
  /// - Showing a splash screen while data loads
  /// - Ensuring all data is available before showing the main UI
  /// - Testing purposes
  static Future<void> preloadData() async {
    try {
      AppLogger.info('Preloading app data', tag: 'AppInitializer');
      
      // Note: Actual data loading is handled by providers
      // This method is a placeholder for future enhancements
      // where we might want to preload data before the UI is shown
      
      AppLogger.info('App data preloaded successfully', tag: 'AppInitializer');
    } catch (error, stackTrace) {
      AppLogger.error(
        'Error preloading app data',
        error: error,
        stackTrace: stackTrace,
        tag: 'AppInitializer',
      );
      // Don't rethrow - preloading is optional
    }
  }
}
