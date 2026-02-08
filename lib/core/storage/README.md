# Local Storage Service

## Overview

The `LocalStorageService` provides a clean interface for managing local data persistence using Hive. It handles storage operations for servers, hosts, settings, and metrics cache.

## Features

- **Server Management**: Save, retrieve, update, and delete Prometheus servers
- **Host Management**: Manage hosts associated with servers
- **Active Host Tracking**: Remember which host the user is currently monitoring
- **Metrics Caching**: Cache metrics data with automatic TTL expiration
- **Settings Storage**: Store app settings like theme mode and last sync time
- **Data Cleanup**: Clear all data when user signs out

## Usage

### Initialization

The service is initialized automatically when `HiveService.init()` is called during app startup:

```dart
await HiveService.init();
final storageService = LocalStorageService();
```

### Server Operations

```dart
// Save multiple servers
final servers = [
  PrometheusServerModel(
    id: '1',
    url: 'http://localhost:9090',
    name: 'Production Server',
    isAvailable: true,
  ),
];
await storageService.saveServers(servers);

// Get all servers
final allServers = storageService.getServers();

// Save a single server
await storageService.saveServer(server);

// Get a specific server
final server = storageService.getServer('1');

// Delete a server
await storageService.deleteServer('1');
```

### Host Operations

```dart
// Save multiple hosts
final hosts = [
  HostModel(
    id: '1',
    serverId: 'server1',
    name: 'Web Server',
    instance: 'localhost:9100',
    labels: {'job': 'node'},
  ),
];
await storageService.saveHosts(hosts);

// Get all hosts
final allHosts = storageService.getHosts();

// Get hosts for a specific server
final serverHosts = storageService.getHostsForServer('server1');

// Save a single host
await storageService.saveHost(host);

// Delete a host
await storageService.deleteHost('1');
```

### Active Host Management

```dart
// Set the active host
await storageService.saveActiveHostId('host123');

// Get the active host ID
final activeHostId = storageService.getActiveHostId();

// Clear the active host
await storageService.clearActiveHostId();
```

### Metrics Caching

```dart
// Cache metrics data
final metricsData = {
  'cpu_usage': 75.5,
  'ram_usage': 60.2,
  'timestamp': DateTime.now().toIso8601String(),
};
await storageService.cacheMetrics('server1_host1_cpu', metricsData);

// Retrieve cached metrics (with default 60-second TTL)
final cached = storageService.getCachedMetrics('server1_host1_cpu');

// Retrieve with custom TTL
final cached = storageService.getCachedMetrics(
  'server1_host1_cpu',
  ttl: Duration(minutes: 5),
);

// Clear all cached metrics
await storageService.clearMetricsCache();

// Clear only expired cache entries
await storageService.clearExpiredCache();
```

### Settings Management

```dart
// Save theme mode
await storageService.saveThemeMode('dark');
final themeMode = storageService.getThemeMode();

// Save last sync timestamp
await storageService.saveLastSync(DateTime.now());
final lastSync = storageService.getLastSync();
```

### Clear All Data

```dart
// Clear all data (useful when user signs out)
await storageService.clearAll();
```

## Cache Key Format

For metrics caching, use the following key format:
```
{server_id}_{host_id}_{metric_name}
```

Example: `server1_host1_cpu_usage`

## TTL (Time To Live)

- Default cache TTL: **60 seconds** (as per design document)
- Custom TTL can be specified when retrieving cached data
- Expired cache entries are automatically deleted when accessed
- Use `clearExpiredCache()` to periodically clean up old entries

## Testing

The service includes comprehensive unit tests covering:
- All CRUD operations for servers and hosts
- Active host management
- Metrics caching with TTL
- Settings storage
- Edge cases and error handling

Run tests with:
```bash
flutter test test/core/storage/local_storage_service_test.dart
```

## Requirements Satisfied

This implementation satisfies the following requirements from the design document:

- **9.1**: Store list of Prometheus servers locally
- **9.2**: Immediately save changes when servers are added/modified
- **9.3**: Store list of hosts for each server
- **9.4**: Save and restore active host selection
- **8.7**: Cache last received metrics data for offline access

## Architecture

The service follows Clean Architecture principles:
- Located in the `core/storage` layer
- Used by repositories in the data layer
- Independent of business logic and presentation
- Easily testable with mock boxes
