import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/core/storage/hive_service.dart';
import 'package:prometheus_mobile_monitor/core/storage/local_storage_service.dart';
import 'package:prometheus_mobile_monitor/core/utils/logger.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/datasources/prometheus_api_client.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/repositories/server_repository.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/entities/prometheus_server.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/repositories/i_server_repository.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/providers/server_state.dart';

/// StateNotifier for managing server state
class ServerNotifier extends StateNotifier<ServerState> {
  final IServerRepository _serverRepository;

  ServerNotifier(this._serverRepository) : super(const ServerInitial()) {
    // Load servers on initialization
    loadServers();
  }

  /// Load all servers from storage
  /// Validates: Requirements 10.4, 10.7
  Future<void> loadServers() async {
    state = const ServerLoading();

    try {
      final result = await _serverRepository.getServers();

      result.fold(
        (failure) {
          AppLogger.error(
            'Failed to load servers',
            error: failure,
            tag: 'ServerProvider',
          );
          state = ServerError(failure);
        },
        (servers) {
          state = ServerLoaded(servers: servers);
        },
      );
    } catch (error, stackTrace) {
      AppLogger.critical(
        'Critical error loading servers',
        error: error,
        stackTrace: stackTrace,
        tag: 'ServerProvider',
      );
      state = ServerError(
        UnexpectedFailure(
          message: 'Непредвиденная ошибка при загрузке серверов',
          originalError: error,
        ),
      );
    }
  }

  /// Add a new server
  /// Validates: Requirements 10.4, 10.7
  /// Returns the ID of the newly added server, or null if failed
  Future<String?> addServer(String url, String name) async {
    state = const ServerLoading();

    try {
      final result = await _serverRepository.addServer(url, name);

      return await result.fold(
        (failure) {
          AppLogger.error(
            'Failed to add server',
            error: failure,
            tag: 'ServerProvider',
          );
          // Try to keep existing servers if available
          final currentServers = _getCurrentServers();
          state = ServerError(failure, servers: currentServers);
          return null;
        },
        (newServer) async {
          // Reload all servers to get updated list
          await loadServers();
          return newServer.id;
        },
      );
    } catch (error, stackTrace) {
      AppLogger.critical(
        'Critical error adding server',
        error: error,
        stackTrace: stackTrace,
        tag: 'ServerProvider',
        context: {'url': url, 'name': name},
      );
      final currentServers = _getCurrentServers();
      state = ServerError(
        UnexpectedFailure(
          message: 'Непредвиденная ошибка при добавлении сервера',
          originalError: error,
        ),
        servers: currentServers,
      );
      return null;
    }
  }

  /// Update an existing server
  Future<void> updateServer(String serverId, String url, String name) async {
    state = const ServerLoading();

    // Get current servers
    final currentServers = _getCurrentServers();
    if (currentServers == null) {
      await loadServers();
      return;
    }

    // Find the server to update
    final serverIndex = currentServers.indexWhere((s) => s.id == serverId);
    if (serverIndex == -1) {
      state = ServerError(
        const ValidationFailure('Server not found'),
        servers: currentServers,
      );
      return;
    }

    // Create updated server
    final oldServer = currentServers[serverIndex];
    final updatedServer = oldServer.copyWith(
      url: url,
      name: name,
    );

    final result = await _serverRepository.updateServer(updatedServer);

    result.fold(
      (failure) {
        state = ServerError(failure, servers: currentServers);
      },
      (_) async {
        // Reload all servers
        await loadServers();
      },
    );
  }

  /// Delete a server
  Future<void> deleteServer(String serverId) async {
    state = const ServerLoading();

    final result = await _serverRepository.deleteServer(serverId);

    result.fold(
      (failure) {
        final currentServers = _getCurrentServers();
        state = ServerError(failure, servers: currentServers);
      },
      (_) async {
        // Reload all servers
        await loadServers();
      },
    );
  }

  /// Check server availability
  Future<bool> checkServerAvailability(String url) async {
    final result = await _serverRepository.checkServerAvailability(url);

    return result.fold(
      (failure) => false,
      (isAvailable) => isAvailable,
    );
  }

  /// Select a server
  void selectServer(String serverId) {
    if (state is ServerLoaded) {
      final currentState = state as ServerLoaded;
      final server = currentState.servers.firstWhere(
        (s) => s.id == serverId,
        orElse: () => currentState.servers.first,
      );

      state = currentState.copyWith(selectedServer: server);
    }
  }

  /// Clear server selection
  void clearSelection() {
    if (state is ServerLoaded) {
      final currentState = state as ServerLoaded;
      state = currentState.copyWith(clearSelection: true);
    }
  }

  /// Reset error state
  void resetError() {
    if (state is ServerError) {
      final errorState = state as ServerError;
      if (errorState.servers != null) {
        state = ServerLoaded(servers: errorState.servers!);
      } else {
        loadServers();
      }
    }
  }

  /// Helper to get current servers from state
  List<PrometheusServer>? _getCurrentServers() {
    if (state is ServerLoaded) {
      return (state as ServerLoaded).servers;
    } else if (state is ServerError) {
      return (state as ServerError).servers;
    }
    return null;
  }
}

/// Provider for LocalStorageService
final localStorageServiceProvider = Provider<LocalStorageService>((ref) {
  return LocalStorageService(
    serversBox: HiveService.getBox(HiveService.serversBox),
    hostsBox: HiveService.getBox(HiveService.hostsBox),
    settingsBox: HiveService.getBox(HiveService.settingsBox),
    metricsCacheBox: HiveService.getBox(HiveService.metricsCacheBox),
  );
});

/// Provider for PrometheusApiClient
final prometheusApiClientProvider = Provider<PrometheusApiClient>((ref) {
  return PrometheusApiClient();
});

/// Provider for ServerRepository
final serverRepositoryProvider = Provider<IServerRepository>((ref) {
  final storageService = ref.watch(localStorageServiceProvider);
  final apiClient = ref.watch(prometheusApiClientProvider);
  return ServerRepository(
    storageService: storageService,
    apiClient: apiClient,
  );
});

/// Provider for ServerNotifier
final serverProvider = StateNotifierProvider<ServerNotifier, ServerState>((ref) {
  final serverRepository = ref.watch(serverRepositoryProvider);
  return ServerNotifier(serverRepository);
});
