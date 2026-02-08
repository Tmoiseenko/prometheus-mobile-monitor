// Example usage of LocalStorageService in a repository
// This file demonstrates how the service integrates with the repository layer

import 'package:prometheus_mobile_monitor/core/storage/local_storage_service.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/prometheus_server_model.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/host_model.dart';

/// Example: ServerRepository using LocalStorageService
class ServerRepositoryExample {
  final LocalStorageService _storageService;

  ServerRepositoryExample(this._storageService);

  /// Add a new server and save it immediately (Requirement 9.2)
  Future<void> addServer(PrometheusServerModel server) async {
    final servers = _storageService.getServers();
    servers.add(server);
    await _storageService.saveServers(servers);
  }

  /// Get all servers (Requirement 9.1)
  List<PrometheusServerModel> getAllServers() {
    return _storageService.getServers();
  }

  /// Update a server and save immediately (Requirement 9.2)
  Future<void> updateServer(PrometheusServerModel server) async {
    await _storageService.saveServer(server);
  }

  /// Delete a server
  Future<void> deleteServer(String serverId) async {
    await _storageService.deleteServer(serverId);
    
    // Also delete all hosts associated with this server
    final hosts = _storageService.getHostsForServer(serverId);
    for (final host in hosts) {
      await _storageService.deleteHost(host.id);
    }
  }
}

/// Example: HostRepository using LocalStorageService
class HostRepositoryExample {
  final LocalStorageService _storageService;

  HostRepositoryExample(this._storageService);

  /// Add a new host and save it immediately (Requirement 9.3)
  Future<void> addHost(HostModel host) async {
    await _storageService.saveHost(host);
  }

  /// Get all hosts for a specific server (Requirement 9.3)
  List<HostModel> getHostsForServer(String serverId) {
    return _storageService.getHostsForServer(serverId);
  }

  /// Set the active host (Requirement 9.4)
  Future<void> setActiveHost(String hostId) async {
    await _storageService.saveActiveHostId(hostId);
  }

  /// Get the active host (Requirement 9.4)
  HostModel? getActiveHost() {
    final activeHostId = _storageService.getActiveHostId();
    if (activeHostId == null) return null;
    return _storageService.getHost(activeHostId);
  }
}

/// Example: MetricsRepository using LocalStorageService for caching
class MetricsRepositoryExample {
  final LocalStorageService _storageService;

  MetricsRepositoryExample(this._storageService);

  /// Get metrics with caching (Requirement 8.7)
  Future<Map<String, dynamic>?> getMetrics(
    String serverId,
    String hostId,
    String metricName,
  ) async {
    final cacheKey = '${serverId}_${hostId}_$metricName';
    
    // Try to get from cache first
    final cached = _storageService.getCachedMetrics(cacheKey);
    if (cached != null) {
      return cached;
    }

    // If not in cache, fetch from API (simulated here)
    final freshData = await _fetchFromApi(serverId, hostId, metricName);
    
    // Cache the fresh data
    await _storageService.cacheMetrics(cacheKey, freshData);
    
    return freshData;
  }

  /// Simulate API fetch
  Future<Map<String, dynamic>> _fetchFromApi(
    String serverId,
    String hostId,
    String metricName,
  ) async {
    // This would be replaced with actual API call
    return {
      'value': 75.5,
      'timestamp': DateTime.now().toIso8601String(),
    };
  }

  /// Get metrics from cache only (for offline mode)
  Map<String, dynamic>? getCachedMetrics(
    String serverId,
    String hostId,
    String metricName,
  ) {
    final cacheKey = '${serverId}_${hostId}_$metricName';
    return _storageService.getCachedMetrics(cacheKey);
  }
}

/// Example: AppInitializer loading settings on startup
class AppInitializerExample {
  final LocalStorageService _storageService;

  AppInitializerExample(this._storageService);

  /// Load all settings on app startup (Requirement 9.5)
  Future<AppState> loadSettings() async {
    final servers = _storageService.getServers();
    final hosts = _storageService.getHosts();
    final activeHostId = _storageService.getActiveHostId();
    final themeMode = _storageService.getThemeMode();
    final lastSync = _storageService.getLastSync();

    return AppState(
      servers: servers,
      hosts: hosts,
      activeHostId: activeHostId,
      themeMode: themeMode,
      lastSync: lastSync,
    );
  }

  /// Clear all data on sign out (Requirement 9.7)
  Future<void> signOut() async {
    await _storageService.clearAll();
  }
}

/// Example app state
class AppState {
  final List<PrometheusServerModel> servers;
  final List<HostModel> hosts;
  final String? activeHostId;
  final String? themeMode;
  final DateTime? lastSync;

  AppState({
    required this.servers,
    required this.hosts,
    this.activeHostId,
    this.themeMode,
    this.lastSync,
  });
}
