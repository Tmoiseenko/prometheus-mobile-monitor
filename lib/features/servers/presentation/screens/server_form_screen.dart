import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/providers/server_provider.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/providers/server_state.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/screens/host_selection_screen.dart';

/// Screen for adding or editing a Prometheus server
class ServerFormScreen extends ConsumerStatefulWidget {
  final String? serverId; // null for add, non-null for edit

  const ServerFormScreen({super.key, this.serverId});

  @override
  ConsumerState<ServerFormScreen> createState() => _ServerFormScreenState();
}

class _ServerFormScreenState extends ConsumerState<ServerFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _urlController = TextEditingController();

  bool _isCheckingAvailability = false;
  bool? _serverAvailable;
  String? _availabilityMessage;

  @override
  void initState() {
    super.initState();
    _loadServerData();
  }

  void _loadServerData() {
    if (widget.serverId != null) {
      // Load existing server data for editing
      final serverState = ref.read(serverProvider);
      if (serverState is ServerLoaded) {
        final server = serverState.servers.firstWhere(
          (s) => s.id == widget.serverId,
          orElse: () => serverState.servers.first,
        );
        _nameController.text = server.name;
        _urlController.text = server.url;
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final serverState = ref.watch(serverProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.serverId == null ? 'Добавить сервер' : 'Редактировать сервер'),
      ),
      body: _buildBody(serverState),
    );
  }

  Widget _buildBody(ServerState state) {
    if (state is ServerLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Сохранение...'),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Название сервера',
                hintText: 'Например: Production Server',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.label),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Введите название сервера';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _urlController,
              decoration: const InputDecoration(
                labelText: 'URL сервера',
                hintText: 'http://localhost:9090',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.link),
              ),
              keyboardType: TextInputType.url,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Введите URL сервера';
                }
                if (!_isValidUrl(value.trim())) {
                  return 'Введите корректный URL (http:// или https://)';
                }
                return null;
              },
              onChanged: (_) {
                // Reset availability check when URL changes
                setState(() {
                  _serverAvailable = null;
                  _availabilityMessage = null;
                });
              },
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _isCheckingAvailability ? null : _checkAvailability,
              icon: _isCheckingAvailability
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_circle),
              label: Text(_isCheckingAvailability
                  ? 'Проверка...'
                  : 'Проверить доступность'),
            ),
            if (_availabilityMessage != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _serverAvailable == true
                      ? Colors.green.withOpacity(0.1)
                      : Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _serverAvailable == true ? Colors.green : Colors.orange,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _serverAvailable == true ? Icons.check_circle : Icons.warning,
                      color: _serverAvailable == true ? Colors.green : Colors.orange,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _availabilityMessage!,
                        style: TextStyle(
                          color: _serverAvailable == true ? Colors.green[800] : Colors.orange[800],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _saveServer,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text(
                widget.serverId == null ? 'Добавить сервер' : 'Сохранить изменения',
                style: const TextStyle(fontSize: 16),
              ),
            ),
            if (state is ServerError) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error, color: Colors.red),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        state.failure.message,
                        style: TextStyle(color: Colors.red[800]),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  bool _isValidUrl(String url) {
    try {
      final uri = Uri.parse(url);
      return uri.hasScheme && (uri.scheme == 'http' || uri.scheme == 'https');
    } catch (e) {
      return false;
    }
  }

  Future<void> _checkAvailability() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isCheckingAvailability = true;
      _serverAvailable = null;
      _availabilityMessage = null;
    });

    final url = _urlController.text.trim();
    final isAvailable = await ref.read(serverProvider.notifier).checkServerAvailability(url);

    setState(() {
      _isCheckingAvailability = false;
      _serverAvailable = isAvailable;
      _availabilityMessage = isAvailable
          ? 'Сервер доступен и готов к использованию'
          : 'Сервер недоступен. Проверьте URL и убедитесь, что сервер запущен.';
    });
  }

  Future<void> _saveServer() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final name = _nameController.text.trim();
    final url = _urlController.text.trim();

    String? newServerId;
    
    if (widget.serverId == null) {
      // Add new server
      newServerId = await ref.read(serverProvider.notifier).addServer(url, name);
    } else {
      // Update existing server
      await ref.read(serverProvider.notifier).updateServer(widget.serverId!, url, name);
      newServerId = widget.serverId;
    }

    // Check if save was successful
    final state = ref.read(serverProvider);
    if (state is ServerLoaded && mounted) {
      // If adding a new server, navigate to host selection
      if (widget.serverId == null && newServerId != null) {
        final server = state.servers.firstWhere(
          (s) => s.id == newServerId,
          orElse: () => state.servers.first,
        );
        
        // Pop the form screen
        Navigator.of(context).pop();
        
        // Navigate to host selection screen
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => HostSelectionScreen(server: server),
          ),
        );
      } else {
        // Just pop for edit
        Navigator.of(context).pop();
      }
    }
  }
}
