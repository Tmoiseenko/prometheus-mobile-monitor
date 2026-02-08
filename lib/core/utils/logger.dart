import 'dart:developer' as developer;

/// Logger utility for the application
/// 
/// Provides methods for logging different levels of messages,
/// with special handling for critical errors.
/// Validates: Requirements 10.7
class AppLogger {
  static const String _appTag = 'PrometheusMonitor';

  /// Log an informational message
  static void info(String message, {String? tag}) {
    developer.log(
      message,
      name: tag ?? _appTag,
      level: 800, // INFO level
    );
  }

  /// Log a warning message
  static void warning(String message, {String? tag}) {
    developer.log(
      message,
      name: tag ?? _appTag,
      level: 900, // WARNING level
    );
  }

  /// Log an error message
  static void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    String? tag,
  }) {
    developer.log(
      message,
      name: tag ?? _appTag,
      level: 1000, // ERROR level
      error: error,
      stackTrace: stackTrace,
    );
  }

  /// Log a critical error with full stack trace
  /// 
  /// Critical errors are those that prevent core functionality from working.
  /// Validates: Requirements 10.7
  static void critical(
    String message, {
    required Object error,
    required StackTrace stackTrace,
    String? tag,
    Map<String, dynamic>? context,
  }) {
    final contextStr = context != null
        ? '\nContext: ${context.entries.map((e) => '${e.key}=${e.value}').join(', ')}'
        : '';
    
    developer.log(
      '🔴 CRITICAL ERROR: $message$contextStr',
      name: tag ?? _appTag,
      level: 1200, // CRITICAL level
      error: error,
      stackTrace: stackTrace,
    );

    // In production, this would also send to a crash reporting service
    // like Firebase Crashlytics or Sentry
  }

  /// Log a debug message (only in debug mode)
  static void debug(String message, {String? tag}) {
    assert(() {
      developer.log(
        message,
        name: tag ?? _appTag,
        level: 500, // DEBUG level
      );
      return true;
    }());
  }

  /// Log a network request
  static void networkRequest(
    String method,
    String url, {
    Map<String, dynamic>? params,
  }) {
    debug(
      '→ $method $url${params != null ? ' $params' : ''}',
      tag: 'Network',
    );
  }

  /// Log a network response
  static void networkResponse(
    String method,
    String url,
    int statusCode, {
    String? body,
  }) {
    debug(
      '← $method $url [$statusCode]${body != null ? '\n$body' : ''}',
      tag: 'Network',
    );
  }

  /// Log a network error
  static void networkError(
    String method,
    String url,
    Object error, {
    StackTrace? stackTrace,
  }) {
    AppLogger.error(
      '✗ $method $url failed',
      error: error,
      stackTrace: stackTrace,
      tag: 'Network',
    );
  }
}
