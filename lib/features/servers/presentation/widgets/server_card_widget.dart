import 'package:flutter/material.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/entities/prometheus_server.dart';

/// Widget to display a server card in the list
class ServerCardWidget extends StatelessWidget {
  final PrometheusServer server;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const ServerCardWidget({
    super.key,
    required this.server,
    this.onTap,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: server.isAvailable ? Colors.green : Colors.red,
          child: Icon(
            server.isAvailable ? Icons.check : Icons.close,
            color: Colors.white,
          ),
        ),
        title: Text(
          server.name,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              server.url,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              server.isAvailable ? 'Доступен' : 'Недоступен',
              style: TextStyle(
                fontSize: 12,
                color: server.isAvailable ? Colors.green : Colors.red,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (server.lastChecked != null) ...[
              const SizedBox(height: 2),
              Text(
                'Проверено: ${_formatDateTime(server.lastChecked!)}',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[500],
                ),
              ),
            ],
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onEdit != null)
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: onEdit,
                tooltip: 'Редактировать',
              ),
            if (onDelete != null)
              IconButton(
                icon: const Icon(Icons.delete),
                color: Colors.red,
                onPressed: onDelete,
                tooltip: 'Удалить',
              ),
          ],
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'только что';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} мин назад';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} ч назад';
    } else {
      return '${difference.inDays} дн назад';
    }
  }
}
