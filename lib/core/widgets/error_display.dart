import 'package:flutter/material.dart';

/// A widget that displays an error message with a retry button.
/// 
/// Used throughout the app to display user-friendly error messages
/// and provide the ability to retry failed operations.
/// Validates: Requirements 10.3, 10.4
class ErrorDisplay extends StatelessWidget {
  /// The error message to display
  final String message;
  
  /// Optional detailed error information (for debugging)
  final String? details;
  
  /// Callback function to retry the failed operation
  final VoidCallback? onRetry;
  
  /// Optional icon to display
  final IconData icon;
  
  /// Whether to show the details section
  final bool showDetails;

  const ErrorDisplay({
    super.key,
    required this.message,
    this.details,
    this.onRetry,
    this.icon = Icons.error_outline,
    this.showDetails = false,
  });

  /// Factory constructor for network errors
  factory ErrorDisplay.network({
    VoidCallback? onRetry,
  }) {
    return ErrorDisplay(
      message: 'Ошибка соединения',
      details: 'Не удалось подключиться к серверу. Проверьте подключение к интернету.',
      onRetry: onRetry,
      icon: Icons.wifi_off,
    );
  }

  /// Factory constructor for server errors
  factory ErrorDisplay.server({
    required String message,
    VoidCallback? onRetry,
  }) {
    return ErrorDisplay(
      message: 'Ошибка сервера',
      details: message,
      onRetry: onRetry,
      icon: Icons.cloud_off,
    );
  }

  /// Factory constructor for timeout errors
  factory ErrorDisplay.timeout({
    VoidCallback? onRetry,
  }) {
    return ErrorDisplay(
      message: 'Превышено время ожидания',
      details: 'Сервер не отвечает. Попробуйте еще раз.',
      onRetry: onRetry,
      icon: Icons.access_time,
    );
  }

  /// Factory constructor for data not found errors
  factory ErrorDisplay.notFound({
    String? message,
    VoidCallback? onRetry,
  }) {
    return ErrorDisplay(
      message: message ?? 'Данные не найдены',
      details: 'Запрошенные данные недоступны.',
      onRetry: onRetry,
      icon: Icons.search_off,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Error Icon
            Icon(
              icon,
              size: 64,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 16),
            
            // Error Message
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.error,
                fontWeight: FontWeight.bold,
              ),
            ),
            
            // Details (if provided)
            if (details != null && (showDetails || details!.length < 100)) ...[
              const SizedBox(height: 8),
              Text(
                details!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.7),
                ),
              ),
            ],
            
            // Retry Button
            if (onRetry != null) ...[
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Повторить попытку'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A compact error display for inline use
class CompactErrorDisplay extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const CompactErrorDisplay({
    super.key,
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline,
            color: theme.colorScheme.error,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.refresh, size: 20),
              onPressed: onRetry,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              color: theme.colorScheme.error,
            ),
          ],
        ],
      ),
    );
  }
}
