import 'package:hive/hive.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/prometheus_server_model.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/host_model.dart';
import 'package:prometheus_mobile_monitor/core/storage/hive_service.dart';
import 'package:prometheus_mobile_monitor/core/security/encryption_service.dart';

/// Service for managing local storage operations using Hive
/// Provides methods for storing and retrieving servers, hosts, and metrics cache
class LocalStorageService {
  final Box _serversBox;
  final Box _hostsBox;
  final Box _settingsBox;
  final Box _metricsCacheBox;
  final Box _secureSettingsBox;
  final EncryptionService _encryptionService;

  LocalStorageService({
    Box? serversBox,
    Box? hostsBox,
    Box? settingsBox,
    Box? metricsCacheBox,
    Box? secureSettingsBox,
    EncryptionService? encryptionService,
  })  : _serversBox = serversBox ?? HiveService.getBox(HiveService.serversBox),
        _hostsBox = hostsBox ?? HiveService.getBox(HiveService.hostsBox),
        _settingsBox = settingsBox ?? HiveService.getBox(HiveService.settingsBox),
        _metricsCacheBox = metricsCacheBox ?? HiveService.getBox(HiveService.metricsCacheBox),
        _secureSettingsBox = secureSettingsBox ?? HiveService.getBox(HiveService.secureSettingsBox),
        _encryptionService = encryptionService ?? EncryptionService();

  // ==================== Server Methods ====================

  /// Save a list of servers to local storage
  /// Replaces all existing servers with the provided list
  Future<void> saveServers(List<PrometheusServerModel> servers) async {
    await _serversBox.clear();
    for (final server in servers) {
      await _serversBox.put(server.id, server);
    }
  }

  /// Get all servers from local storage
  /// Returns an empty list if no servers are stored
  List<PrometheusServerModel> getServers() {
    final servers = _serversBox.values
        .whereType<PrometheusServerModel>()
        .toList();
    return servers;
  }

  /// Save a single server to local storage
  /// If a server with the same ID exists, it will be replaced
  Future<void> saveServer(PrometheusServerModel server) async {
    await _serversBox.put(server.id, server);
  }

  /// Delete a server from local storage by ID
  Future<void> deleteServer(String serverId) async {
    await _serversBox.delete(serverId);
  }

  /// Get a single server by ID
  /// Returns null if the server is not found
  PrometheusServerModel? getServer(String serverId) {
    return _serversBox.get(serverId) as PrometheusServerModel?;
  }

  // ==================== Host Methods ====================

  /// Save a list of hosts to local storage
  /// Replaces all existing hosts with the provided list
  Future<void> saveHosts(List<HostModel> hosts) async {
    await _hostsBox.clear();
    for (final host in hosts) {
      await _hostsBox.put(host.id, host);
    }
  }

  /// Get all hosts from local storage
  /// Returns an empty list if no hosts are stored
  List<HostModel> getHosts() {
    final hosts = _hostsBox.values
        .whereType<HostModel>()
        .toList();
    return hosts;
  }

  /// Get hosts for a specific server
  /// Returns an empty list if no hosts are found for the server
  List<HostModel> getHostsForServer(String serverId) {
    final allHosts = getHosts();
    return allHosts.where((host) => host.serverId == serverId).toList();
  }

  /// Save a single host to local storage
  /// If a host with the same ID exists, it will be replaced
  Future<void> saveHost(HostModel host) async {
    await _hostsBox.put(host.id, host);
  }

  /// Delete a host from local storage by ID
  Future<void> deleteHost(String hostId) async {
    await _hostsBox.delete(hostId);
  }

  /// Get a single host by ID
  /// Returns null if the host is not found
  HostModel? getHost(String hostId) {
    return _hostsBox.get(hostId) as HostModel?;
  }

  // ==================== Active Host Methods ====================

  /// Save the active host ID to settings
  /// This is used to remember which host the user is currently monitoring
  Future<void> saveActiveHostId(String hostId) async {
    await _settingsBox.put('active_host_id', hostId);
  }

  /// Get the active host ID from settings
  /// Returns null if no active host is set
  String? getActiveHostId() {
    return _settingsBox.get('active_host_id') as String?;
  }

  /// Clear the active host ID from settings
  Future<void> clearActiveHostId() async {
    await _settingsBox.delete('active_host_id');
  }

  // ==================== Metrics Cache Methods ====================

  /// Cache metrics data with a specific key
  /// The key should be formatted as: '{server_id}_{host_id}_{metric_name}'
  /// Data is stored as JSON-compatible Map
  Future<void> cacheMetrics(String key, Map<String, dynamic> data) async {
    final cacheEntry = {
      'data': data,
      'timestamp': DateTime.now().toIso8601String(),
    };
    await _metricsCacheBox.put(key, cacheEntry);
  }

  /// Get cached metrics data by key
  /// Returns null if the cache entry is not found or has expired
  /// Cache TTL is 60 seconds as per design document
  Map<String, dynamic>? getCachedMetrics(String key, {Duration ttl = const Duration(seconds: 60)}) {
    final cacheEntry = _metricsCacheBox.get(key) as Map<dynamic, dynamic>?;
    
    if (cacheEntry == null) {
      return null;
    }

    // Check if cache has expired
    final timestampStr = cacheEntry['timestamp'] as String?;
    if (timestampStr != null) {
      final timestamp = DateTime.parse(timestampStr);
      final now = DateTime.now();
      if (now.difference(timestamp) > ttl) {
        // Cache expired, delete it
        _metricsCacheBox.delete(key);
        return null;
      }
    }

    return Map<String, dynamic>.from(cacheEntry['data'] as Map);
  }

  /// Clear all cached metrics
  Future<void> clearMetricsCache() async {
    await _metricsCacheBox.clear();
  }

  /// Clear expired cache entries
  /// This can be called periodically to clean up old cache data
  Future<void> clearExpiredCache({Duration ttl = const Duration(seconds: 60)}) async {
    final now = DateTime.now();
    final keysToDelete = <String>[];

    for (final key in _metricsCacheBox.keys) {
      final cacheEntry = _metricsCacheBox.get(key) as Map<dynamic, dynamic>?;
      if (cacheEntry != null) {
        final timestampStr = cacheEntry['timestamp'] as String?;
        if (timestampStr != null) {
          final timestamp = DateTime.parse(timestampStr);
          if (now.difference(timestamp) > ttl) {
            keysToDelete.add(key as String);
          }
        }
      }
    }

    for (final key in keysToDelete) {
      await _metricsCacheBox.delete(key);
    }
  }

  // ==================== Settings Methods ====================

  /// Save theme mode setting
  Future<void> saveThemeMode(String themeMode) async {
    await _settingsBox.put('theme_mode', themeMode);
  }

  /// Get theme mode setting
  /// Returns null if not set
  String? getThemeMode() {
    return _settingsBox.get('theme_mode') as String?;
  }

  /// Save last sync timestamp
  Future<void> saveLastSync(DateTime timestamp) async {
    await _settingsBox.put('last_sync', timestamp.toIso8601String());
  }

  /// Get last sync timestamp
  /// Returns null if not set
  DateTime? getLastSync() {
    final timestampStr = _settingsBox.get('last_sync') as String?;
    return timestampStr != null ? DateTime.parse(timestampStr) : null;
  }

  // ==================== Clear All Data ====================

  /// Clear all data from all boxes
  /// This should be called when the user signs out
  Future<void> clearAll() async {
    await _serversBox.clear();
    await _hostsBox.clear();
    await _settingsBox.clear();
    await _metricsCacheBox.clear();
    await _secureSettingsBox.clear();
  }

  // ==================== Secure Authentication Token Methods ====================

  /// Save authentication token securely
  /// The token is stored in an encrypted box
  Future<void> saveAuthToken(String token) async {
    await _secureSettingsBox.put('auth_token', token);
  }

  /// Get authentication token
  /// Returns null if no token is stored
  String? getAuthToken() {
    return _secureSettingsBox.get('auth_token') as String?;
  }

  /// Delete authentication token
  Future<void> deleteAuthToken() async {
    await _secureSettingsBox.delete('auth_token');
  }

  /// Check if authentication token exists
  bool hasAuthToken() {
    return _secureSettingsBox.containsKey('auth_token');
  }

  // ==================== Secure URL Methods ====================

  /// Save a server with URL that may contain credentials
  /// If the URL contains credentials (username:password), they are encrypted separately
  Future<void> saveServerWithEncryption(PrometheusServerModel server) async {
    // Check if URL contains credentials
    if (_encryptionService.urlContainsCredentials(server.url)) {
      // Extract credentials from URL
      final extracted = _encryptionService.extractCredentialsFromUrl(server.url);
      final sanitizedUrl = extracted['url']!;
      final credentials = extracted['credentials']!;
      
      // Encrypt credentials
      final encryptedCredentials = _encryptionService.encryptString(credentials);
      
      // Store encrypted credentials separately
      await _secureSettingsBox.put('server_credentials_${server.id}', encryptedCredentials);
      
      // Save server with sanitized URL
      final sanitizedServer = PrometheusServerModel(
        id: server.id,
        url: sanitizedUrl,
        name: server.name,
        isAvailable: server.isAvailable,
        lastChecked: server.lastChecked,
      );
      
      await _serversBox.put(server.id, sanitizedServer);
    } else {
      // No credentials in URL, save normally
      await _serversBox.put(server.id, server);
    }
  }

  /// Get a server and reconstruct URL with decrypted credentials if they exist
  PrometheusServerModel? getServerWithDecryption(String serverId) {
    final server = _serversBox.get(serverId) as PrometheusServerModel?;
    
    if (server == null) {
      return null;
    }
    
    // Check if there are stored credentials for this server
    final encryptedCredentials = _secureSettingsBox.get('server_credentials_$serverId') as String?;
    
    if (encryptedCredentials != null) {
      // Decrypt credentials
      final credentials = _encryptionService.decryptString(encryptedCredentials);
      
      if (credentials != null) {
        // Reconstruct URL with credentials
        final fullUrl = _encryptionService.reconstructUrlWithCredentials(server.url, credentials);
        
        return PrometheusServerModel(
          id: server.id,
          url: fullUrl,
          name: server.name,
          isAvailable: server.isAvailable,
          lastChecked: server.lastChecked,
        );
      }
    }
    
    return server;
  }

  /// Delete server credentials when server is deleted
  Future<void> deleteServerCredentials(String serverId) async {
    await _secureSettingsBox.delete('server_credentials_$serverId');
  }

  /// Get all servers with decrypted URLs
  List<PrometheusServerModel> getServersWithDecryption() {
    final servers = _serversBox.values
        .whereType<PrometheusServerModel>()
        .toList();
    
    // Decrypt credentials for each server if they exist
    return servers.map((server) {
      final encryptedCredentials = _secureSettingsBox.get('server_credentials_${server.id}') as String?;
      
      if (encryptedCredentials != null) {
        final credentials = _encryptionService.decryptString(encryptedCredentials);
        
        if (credentials != null) {
          final fullUrl = _encryptionService.reconstructUrlWithCredentials(server.url, credentials);
          
          return PrometheusServerModel(
            id: server.id,
            url: fullUrl,
            name: server.name,
            isAvailable: server.isAvailable,
            lastChecked: server.lastChecked,
          );
        }
      }
      
      return server;
    }).toList();
  }
}
