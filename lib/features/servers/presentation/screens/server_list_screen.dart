import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/providers/server_provider.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/providers/server_state.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/screens/server_form_screen.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/widgets/server_card_widget.dart';

/// Screen to display and manage the list of Prometheus servers
class ServerListScreen extends ConsumerWidget {
  const ServerListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final serverState = ref.watch(serverProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Серверы Prometheus'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.read(serverProvider.notifier).loadServers();
            },
            tooltip: 'Обновить',
          ),
        ],
      ),
      body: _buildBody(context, ref, serverState),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToAddServer(context),
        child: const Icon(Icons.add),
        tooltip: 'Добавить сервер',
      ),
    );
  }

  Widget _buildBody(BuildContext context, WidgetRef ref, ServerState state) {
    if (state is ServerLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (state is ServerError) {
      return _buildErrorState(context, ref, state);
    }

    if (state is ServerLoaded) {
      if (state.servers.isEmpty) {
        return _buildEmptyState(context);
      }
      return _buildServerList(context, ref, state);
    }

    // Initial state
    return _buildEmptyState(context);
  }

  Widget _buildServerList(BuildContext context, WidgetRef ref, ServerLoaded state) {
    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(serverProvider.notifier).loadServers();
      },
      child: ListView.builder(
        itemCount: state.servers.length,
        itemBuilder: (context, index) {
          final server = state.servers[index];
          return ServerCardWidget(
            server: server,
            onTap: () {
              ref.read(serverProvider.notifier).selectServer(server.id);
              Navigator.of(context).pop(server);
            },
            onEdit: () => _navigateToEditServer(context, server.id),
            onDelete: () => _showDeleteConfirmation(context, ref, server.id, server.name),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.dns_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Нет серверов',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Добавьте сервер Prometheus для начала мониторинга',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => _navigateToAddServer(context),
            icon: const Icon(Icons.add),
            label: const Text('Добавить сервер'),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, WidgetRef ref, ServerError state) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 80,
              color: Colors.red[400],
            ),
            const SizedBox(height: 16),
            Text(
              'Ошибка',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              state.failure.message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                ref.read(serverProvider.notifier).resetError();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Повторить'),
            ),
            if (state.servers != null && state.servers!.isNotEmpty) ...[
              const SizedBox(height: 16),
              TextButton(
                onPressed: () {
                  ref.read(serverProvider.notifier).resetError();
                },
                child: const Text('Показать сохраненные серверы'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _navigateToAddServer(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const ServerFormScreen(),
      ),
    );
  }

  void _navigateToEditServer(BuildContext context, String serverId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ServerFormScreen(serverId: serverId),
      ),
    );
  }

  void _showDeleteConfirmation(
    BuildContext context,
    WidgetRef ref,
    String serverId,
    String serverName,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить сервер?'),
        content: Text('Вы уверены, что хотите удалить сервер "$serverName"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              ref.read(serverProvider.notifier).deleteServer(serverId);
            },
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
  }
}
