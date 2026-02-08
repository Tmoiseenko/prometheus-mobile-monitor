import 'package:flutter/material.dart';

/// A widget that displays an empty state with a message and optional action.
/// 
/// Used throughout the app to indicate when there's no data to display
/// and guide users on what to do next.
/// Validates: Requirements 10.1
class EmptyState extends StatelessWidget {
  /// The main message to display
  final String message;
  
  /// Optional description providing more context
  final String? description;
  
  /// Optional icon to display
  final IconData icon;
  
  /// Optional action button label
  final String? actionLabel;
  
  /// Optional action button callback
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.message,
    this.description,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
  });

  /// Factory constructor for no servers state
  factory EmptyState.noServers({
    required VoidCallback onAddServer,
  }) {
    return EmptyState(
      message: 'Нет добавленных серверов',
      description: 'Добавьте сервер Prometheus для начала мониторинга',
      icon: Icons.dns_outlined,
      actionLabel: 'Добавить сервер',
      onAction: onAddServer,
    );
  }

  /// Factory constructor for no hosts state
  factory EmptyState.noHosts({
    required VoidCallback onAddHost,
  }) {
    return EmptyState(
      message: 'Нет добавленных хостов',
      description: 'Добавьте хост для мониторинга метрик',
      icon: Icons.computer_outlined,
      actionLabel: 'Добавить хост',
      onAction: onAddHost,
    );
  }

  /// Factory constructor for no active host state
  factory EmptyState.noActiveHost({
    required VoidCallback onSelectHost,
  }) {
    return EmptyState(
      message: 'Хост не выбран',
      description: 'Выберите хост для отображения метрик',
      icon: Icons.touch_app_outlined,
      actionLabel: 'Выбрать хост',
      onAction: onSelectHost,
    );
  }

  /// Factory constructor for no data state
  factory EmptyState.noData({
    String? message,
    String? description,
  }) {
    return EmptyState(
      message: message ?? 'Нет данных',
      description: description ?? 'Данные недоступны для отображения',
      icon: Icons.data_usage_outlined,
    );
  }

  /// Factory constructor for no metrics state
  factory EmptyState.noMetrics({
    VoidCallback? onRefresh,
  }) {
    return EmptyState(
      message: 'Метрики недоступны',
      description: 'Не удалось получить данные метрик с сервера',
      icon: Icons.show_chart_outlined,
      actionLabel: onRefresh != null ? 'Обновить' : null,
      onAction: onRefresh,
    );
  }

  /// Factory constructor for search results
  factory EmptyState.searchResults({
    required String query,
  }) {
    return EmptyState(
      message: 'Ничего не найдено',
      description: 'По запросу "$query" ничего не найдено',
      icon: Icons.search_off,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon
            Icon(
              icon,
              size: 80,
              color: theme.colorScheme.onSurface.withOpacity(0.3),
            ),
            const SizedBox(height: 24),
            
            // Message
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.7),
                fontWeight: FontWeight.bold,
              ),
            ),
            
            // Description
            if (description != null) ...[
              const SizedBox(height: 8),
              Text(
                description!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.5),
                ),
              ),
            ],
            
            // Action Button
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add),
                label: Text(actionLabel!),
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

/// A compact empty state for inline use
class CompactEmptyState extends StatelessWidget {
  final String message;
  final IconData icon;

  const CompactEmptyState({
    super.key,
    required this.message,
    this.icon = Icons.inbox_outlined,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 40,
            color: theme.colorScheme.onSurface.withOpacity(0.3),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.5),
            ),
          ),
        ],
      ),
    );
  }
}
