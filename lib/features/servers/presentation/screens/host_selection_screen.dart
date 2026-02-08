import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/entities/prometheus_server.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/providers/host_provider.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/providers/host_state.dart';

/// Screen to display and manage hosts for a selected Prometheus server
class HostSelectionScreen extends ConsumerStatefulWidget {
  final PrometheusServer server;

  const HostSelectionScreen({
    super.key,
    required this.server,
  });

  @override
  ConsumerState<HostSelectionScreen> createState() => _HostSelectionScreenState();
}

class _HostSelectionScreenState extends ConsumerState<HostSelectionScreen> {
  final _nameController = TextEditingController();
  final _instanceController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    // Load hosts for this server when screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(hostProvider.notifier).loadHostsForServer(widget.server.id);
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _instanceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hostState = ref.watch(hostProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Хосты: ${widget.server.name}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.read(hostProvider.notifier).loadHostsForServer(widget.server.id);
            },
            tooltip: 'Обновить',
          ),
        ],
      ),
      body: _buildBody(context, hostState),
    );
  }

  Widget _buildBody(BuildContext context, HostState state) {
    if (state is HostLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (state is HostError) {
      return _buildErrorState(context, state);
    }

    if (state is HostLoaded) {
      if (state.hosts.isEmpty) {
        return _buildEmptyState(context);
      }
      return _buildHostList(context, state);
    }

    // Initial state
    return _buildEmptyState(context);
  }

  Widget _buildHostList(BuildContext context, HostLoaded state) {
    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(hostProvider.notifier).loadHostsForServer(widget.server.id);
      },
      child: Column(
        children: [
          // Action buttons
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _fetchHostsFromPrometheus(context),
                    icon: const Icon(Icons.cloud_download),
                    label: const Text('Получить из Prometheus'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showAddHostDialog(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Добавить вручную'),
                  ),
                ),
              ],
            ),
          ),
          // Host list
          Expanded(
            child: ListView.builder(
              itemCount: state.hosts.length,
              itemBuilder: (context, index) {
                final host = state.hosts[index];
                final isActive = state.activeHost?.id == host.id;

                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  elevation: isActive ? 4 : 1,
                  color: isActive ? Theme.of(context).primaryColor.withOpacity(0.1) : null,
                  child: ListTile(
                    leading: Icon(
                      isActive ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                      color: isActive ? Theme.of(context).primaryColor : null,
                    ),
                    title: Text(
                      host.name,
                      style: TextStyle(
                        fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    subtitle: Text(host.instance),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isActive)
                          Chip(
                            label: const Text('Активный'),
                            backgroundColor: Theme.of(context).primaryColor,
                            labelStyle: const TextStyle(color: Colors.white),
                          ),
                        IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () => _showDeleteConfirmation(context, host.id, host.name),
                          tooltip: 'Удалить',
                        ),
                      ],
                    ),
                    onTap: () {
                      ref.read(hostProvider.notifier).setActiveHost(host.id, widget.server.id);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.computer_outlined,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'Нет хостов',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Получите список хостов из Prometheus или добавьте вручную',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => _fetchHostsFromPrometheus(context),
              icon: const Icon(Icons.cloud_download),
              label: const Text('Получить из Prometheus'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _showAddHostDialog(context),
              icon: const Icon(Icons.add),
              label: const Text('Добавить вручную'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, HostError state) {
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
                ref.read(hostProvider.notifier).resetError();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Повторить'),
            ),
            if (state.hosts != null && state.hosts!.isNotEmpty) ...[
              const SizedBox(height: 16),
              TextButton(
                onPressed: () {
                  ref.read(hostProvider.notifier).resetError();
                },
                child: const Text('Показать сохраненные хосты'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _fetchHostsFromPrometheus(BuildContext context) {
    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Получение хостов из Prometheus...'),
              ],
            ),
          ),
        ),
      ),
    );

    // Fetch hosts
    ref
        .read(hostProvider.notifier)
        .fetchHostsFromPrometheus(widget.server.url, widget.server.id)
        .then((_) {
      // Close loading dialog
      if (mounted) {
        Navigator.of(context).pop();

        // Show success message
        final hostState = ref.read(hostProvider);
        if (hostState is HostLoaded) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Получено ${hostState.hosts.length} хостов'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    }).catchError((error) {
      // Close loading dialog
      if (mounted) {
        Navigator.of(context).pop();
      }
    });
  }

  void _showAddHostDialog(BuildContext context) {
    _nameController.clear();
    _instanceController.clear();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Добавить хост'),
        content: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Имя хоста',
                  hintText: 'Например: web-server-1',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Введите имя хоста';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _instanceController,
                decoration: const InputDecoration(
                  labelText: 'Instance (адрес:порт)',
                  hintText: 'Например: localhost:9100',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Введите instance';
                  }
                  // Basic validation for instance format
                  if (!value.contains(':')) {
                    return 'Instance должен быть в формате адрес:порт';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () {
              if (_formKey.currentState!.validate()) {
                Navigator.of(context).pop();
                ref.read(hostProvider.notifier).addHost(
                      widget.server.id,
                      _nameController.text,
                      _instanceController.text,
                    );
              }
            },
            child: const Text('Добавить'),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, String hostId, String hostName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить хост?'),
        content: Text('Вы уверены, что хотите удалить хост "$hostName"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              ref.read(hostProvider.notifier).deleteHost(hostId, widget.server.id);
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
