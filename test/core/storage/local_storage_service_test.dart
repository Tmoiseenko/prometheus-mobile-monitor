import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:prometheus_mobile_monitor/core/storage/local_storage_service.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/prometheus_server_model.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/host_model.dart';

void main() {
  late LocalStorageService service;
  late Box serversBox;
  late Box hostsBox;
  late Box settingsBox;
  late Box metricsCacheBox;

  setUp(() async {
    // Initialize Hive for testing
    Hive.init('./test/hive_test_data');
    
    // Register adapters if not already registered
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(PrometheusServerModelAdapter());
    }
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(HostModelAdapter());
    }

    // Open test boxes
    serversBox = await Hive.openBox('test_servers');
    hostsBox = await Hive.openBox('test_hosts');
    settingsBox = await Hive.openBox('test_settings');
    metricsCacheBox = await Hive.openBox('test_metrics_cache');

    // Create service with test boxes
    service = LocalStorageService(
      serversBox: serversBox,
      hostsBox: hostsBox,
      settingsBox: settingsBox,
      metricsCacheBox: metricsCacheBox,
    );
  });

  tearDown(() async {
    // Clear and close all boxes
    await serversBox.clear();
    await hostsBox.clear();
    await settingsBox.clear();
    await metricsCacheBox.clear();
    await serversBox.close();
    await hostsBox.close();
    await settingsBox.close();
    await metricsCacheBox.close();
    await Hive.deleteFromDisk();
  });

  group('Server Methods', () {
    test('saveServers should save all servers to storage', () async {
      // Arrange
      final servers = [
        PrometheusServerModel(
          id: '1',
          url: 'http://localhost:9090',
          name: 'Server 1',
          isAvailable: true,
          lastChecked: DateTime(2024, 1, 1),
        ),
        PrometheusServerModel(
          id: '2',
          url: 'http://localhost:9091',
          name: 'Server 2',
          isAvailable: false,
          lastChecked: DateTime(2024, 1, 2),
        ),
      ];

      // Act
      await service.saveServers(servers);

      // Assert
      final savedServers = service.getServers();
      expect(savedServers.length, 2);
      expect(savedServers[0].id, '1');
      expect(savedServers[0].url, 'http://localhost:9090');
      expect(savedServers[1].id, '2');
      expect(savedServers[1].name, 'Server 2');
    });

    test('saveServers should replace existing servers', () async {
      // Arrange
      final initialServers = [
        PrometheusServerModel(
          id: '1',
          url: 'http://localhost:9090',
          name: 'Server 1',
          isAvailable: true,
        ),
      ];
      await service.saveServers(initialServers);

      final newServers = [
        PrometheusServerModel(
          id: '2',
          url: 'http://localhost:9091',
          name: 'Server 2',
          isAvailable: false,
        ),
      ];

      // Act
      await service.saveServers(newServers);

      // Assert
      final savedServers = service.getServers();
      expect(savedServers.length, 1);
      expect(savedServers[0].id, '2');
    });

    test('getServers should return empty list when no servers are stored', () {
      // Act
      final servers = service.getServers();

      // Assert
      expect(servers, isEmpty);
    });

    test('saveServer should save a single server', () async {
      // Arrange
      final server = PrometheusServerModel(
        id: '1',
        url: 'http://localhost:9090',
        name: 'Server 1',
        isAvailable: true,
      );

      // Act
      await service.saveServer(server);

      // Assert
      final savedServer = service.getServer('1');
      expect(savedServer, isNotNull);
      expect(savedServer!.id, '1');
      expect(savedServer.url, 'http://localhost:9090');
    });

    test('saveServer should replace existing server with same ID', () async {
      // Arrange
      final server1 = PrometheusServerModel(
        id: '1',
        url: 'http://localhost:9090',
        name: 'Server 1',
        isAvailable: true,
      );
      await service.saveServer(server1);

      final server2 = PrometheusServerModel(
        id: '1',
        url: 'http://localhost:9091',
        name: 'Updated Server',
        isAvailable: false,
      );

      // Act
      await service.saveServer(server2);

      // Assert
      final savedServer = service.getServer('1');
      expect(savedServer!.url, 'http://localhost:9091');
      expect(savedServer.name, 'Updated Server');
      expect(savedServer.isAvailable, false);
    });

    test('deleteServer should remove server from storage', () async {
      // Arrange
      final server = PrometheusServerModel(
        id: '1',
        url: 'http://localhost:9090',
        name: 'Server 1',
        isAvailable: true,
      );
      await service.saveServer(server);

      // Act
      await service.deleteServer('1');

      // Assert
      final savedServer = service.getServer('1');
      expect(savedServer, isNull);
    });

    test('getServer should return null for non-existent server', () {
      // Act
      final server = service.getServer('non-existent');

      // Assert
      expect(server, isNull);
    });
  });

  group('Host Methods', () {
    test('saveHosts should save all hosts to storage', () async {
      // Arrange
      final hosts = [
        HostModel(
          id: '1',
          serverId: 'server1',
          name: 'Host 1',
          instance: 'localhost:9100',
          labels: {'job': 'node'},
        ),
        HostModel(
          id: '2',
          serverId: 'server1',
          name: 'Host 2',
          instance: 'localhost:9101',
          labels: {'job': 'node'},
        ),
      ];

      // Act
      await service.saveHosts(hosts);

      // Assert
      final savedHosts = service.getHosts();
      expect(savedHosts.length, 2);
      expect(savedHosts[0].id, '1');
      expect(savedHosts[1].id, '2');
    });

    test('saveHosts should replace existing hosts', () async {
      // Arrange
      final initialHosts = [
        HostModel(
          id: '1',
          serverId: 'server1',
          name: 'Host 1',
          instance: 'localhost:9100',
          labels: {},
        ),
      ];
      await service.saveHosts(initialHosts);

      final newHosts = [
        HostModel(
          id: '2',
          serverId: 'server2',
          name: 'Host 2',
          instance: 'localhost:9101',
          labels: {},
        ),
      ];

      // Act
      await service.saveHosts(newHosts);

      // Assert
      final savedHosts = service.getHosts();
      expect(savedHosts.length, 1);
      expect(savedHosts[0].id, '2');
    });

    test('getHosts should return empty list when no hosts are stored', () {
      // Act
      final hosts = service.getHosts();

      // Assert
      expect(hosts, isEmpty);
    });

    test('getHostsForServer should return only hosts for specified server', () async {
      // Arrange
      final hosts = [
        HostModel(
          id: '1',
          serverId: 'server1',
          name: 'Host 1',
          instance: 'localhost:9100',
          labels: {},
        ),
        HostModel(
          id: '2',
          serverId: 'server2',
          name: 'Host 2',
          instance: 'localhost:9101',
          labels: {},
        ),
        HostModel(
          id: '3',
          serverId: 'server1',
          name: 'Host 3',
          instance: 'localhost:9102',
          labels: {},
        ),
      ];
      await service.saveHosts(hosts);

      // Act
      final server1Hosts = service.getHostsForServer('server1');

      // Assert
      expect(server1Hosts.length, 2);
      expect(server1Hosts[0].serverId, 'server1');
      expect(server1Hosts[1].serverId, 'server1');
    });

    test('saveHost should save a single host', () async {
      // Arrange
      final host = HostModel(
        id: '1',
        serverId: 'server1',
        name: 'Host 1',
        instance: 'localhost:9100',
        labels: {'job': 'node'},
      );

      // Act
      await service.saveHost(host);

      // Assert
      final savedHost = service.getHost('1');
      expect(savedHost, isNotNull);
      expect(savedHost!.id, '1');
      expect(savedHost.name, 'Host 1');
    });

    test('deleteHost should remove host from storage', () async {
      // Arrange
      final host = HostModel(
        id: '1',
        serverId: 'server1',
        name: 'Host 1',
        instance: 'localhost:9100',
        labels: {},
      );
      await service.saveHost(host);

      // Act
      await service.deleteHost('1');

      // Assert
      final savedHost = service.getHost('1');
      expect(savedHost, isNull);
    });

    test('getHost should return null for non-existent host', () {
      // Act
      final host = service.getHost('non-existent');

      // Assert
      expect(host, isNull);
    });
  });

  group('Active Host Methods', () {
    test('saveActiveHostId should save active host ID', () async {
      // Act
      await service.saveActiveHostId('host123');

      // Assert
      final activeHostId = service.getActiveHostId();
      expect(activeHostId, 'host123');
    });

    test('getActiveHostId should return null when not set', () {
      // Act
      final activeHostId = service.getActiveHostId();

      // Assert
      expect(activeHostId, isNull);
    });

    test('saveActiveHostId should replace existing active host ID', () async {
      // Arrange
      await service.saveActiveHostId('host1');

      // Act
      await service.saveActiveHostId('host2');

      // Assert
      final activeHostId = service.getActiveHostId();
      expect(activeHostId, 'host2');
    });

    test('clearActiveHostId should remove active host ID', () async {
      // Arrange
      await service.saveActiveHostId('host123');

      // Act
      await service.clearActiveHostId();

      // Assert
      final activeHostId = service.getActiveHostId();
      expect(activeHostId, isNull);
    });
  });

  group('Metrics Cache Methods', () {
    test('cacheMetrics should save metrics data with timestamp', () async {
      // Arrange
      final metricsData = {
        'cpu_usage': 75.5,
        'ram_usage': 60.2,
      };

      // Act
      await service.cacheMetrics('server1_host1_cpu', metricsData);

      // Assert
      final cached = service.getCachedMetrics('server1_host1_cpu');
      expect(cached, isNotNull);
      expect(cached!['cpu_usage'], 75.5);
      expect(cached['ram_usage'], 60.2);
    });

    test('getCachedMetrics should return null for non-existent key', () {
      // Act
      final cached = service.getCachedMetrics('non-existent');

      // Assert
      expect(cached, isNull);
    });

    test('getCachedMetrics should return null for expired cache', () async {
      // Arrange
      final metricsData = {'cpu_usage': 75.5};
      await service.cacheMetrics('server1_host1_cpu', metricsData);

      // Wait for cache to expire (using very short TTL for testing)
      await Future.delayed(Duration(milliseconds: 100));

      // Act
      final cached = service.getCachedMetrics(
        'server1_host1_cpu',
        ttl: Duration(milliseconds: 50),
      );

      // Assert
      expect(cached, isNull);
    });

    test('getCachedMetrics should return data within TTL', () async {
      // Arrange
      final metricsData = {'cpu_usage': 75.5};
      await service.cacheMetrics('server1_host1_cpu', metricsData);

      // Act immediately (within TTL)
      final cached = service.getCachedMetrics(
        'server1_host1_cpu',
        ttl: Duration(seconds: 60),
      );

      // Assert
      expect(cached, isNotNull);
      expect(cached!['cpu_usage'], 75.5);
    });

    test('clearMetricsCache should remove all cached metrics', () async {
      // Arrange
      await service.cacheMetrics('key1', {'data': 1});
      await service.cacheMetrics('key2', {'data': 2});

      // Act
      await service.clearMetricsCache();

      // Assert
      expect(service.getCachedMetrics('key1'), isNull);
      expect(service.getCachedMetrics('key2'), isNull);
    });

    test('clearExpiredCache should remove only expired entries', () async {
      // Arrange
      await service.cacheMetrics('key1', {'data': 1});
      await Future.delayed(Duration(milliseconds: 100));
      await service.cacheMetrics('key2', {'data': 2});

      // Act
      await service.clearExpiredCache(ttl: Duration(milliseconds: 50));

      // Assert
      expect(service.getCachedMetrics('key1', ttl: Duration(seconds: 60)), isNull);
      expect(service.getCachedMetrics('key2', ttl: Duration(seconds: 60)), isNotNull);
    });
  });

  group('Settings Methods', () {
    test('saveThemeMode should save theme mode setting', () async {
      // Act
      await service.saveThemeMode('dark');

      // Assert
      final themeMode = service.getThemeMode();
      expect(themeMode, 'dark');
    });

    test('getThemeMode should return null when not set', () {
      // Act
      final themeMode = service.getThemeMode();

      // Assert
      expect(themeMode, isNull);
    });

    test('saveLastSync should save timestamp', () async {
      // Arrange
      final timestamp = DateTime(2024, 1, 1, 12, 0, 0);

      // Act
      await service.saveLastSync(timestamp);

      // Assert
      final lastSync = service.getLastSync();
      expect(lastSync, isNotNull);
      expect(lastSync!.year, 2024);
      expect(lastSync.month, 1);
      expect(lastSync.day, 1);
    });

    test('getLastSync should return null when not set', () {
      // Act
      final lastSync = service.getLastSync();

      // Assert
      expect(lastSync, isNull);
    });
  });

  group('Clear All Data', () {
    test('clearAll should remove all data from all boxes', () async {
      // Arrange
      await service.saveServer(PrometheusServerModel(
        id: '1',
        url: 'http://localhost:9090',
        name: 'Server',
        isAvailable: true,
      ));
      await service.saveHost(HostModel(
        id: '1',
        serverId: 'server1',
        name: 'Host',
        instance: 'localhost:9100',
        labels: {},
      ));
      await service.saveActiveHostId('host1');
      await service.cacheMetrics('key1', {'data': 1});
      await service.saveThemeMode('dark');

      // Act
      await service.clearAll();

      // Assert
      expect(service.getServers(), isEmpty);
      expect(service.getHosts(), isEmpty);
      expect(service.getActiveHostId(), isNull);
      expect(service.getCachedMetrics('key1'), isNull);
      expect(service.getThemeMode(), isNull);
    });
  });

  group('Edge Cases', () {
    test('should handle empty server list', () async {
      // Act
      await service.saveServers([]);

      // Assert
      expect(service.getServers(), isEmpty);
    });

    test('should handle empty host list', () async {
      // Act
      await service.saveHosts([]);

      // Assert
      expect(service.getHosts(), isEmpty);
    });

    test('should handle server with null lastChecked', () async {
      // Arrange
      final server = PrometheusServerModel(
        id: '1',
        url: 'http://localhost:9090',
        name: 'Server',
        isAvailable: true,
        lastChecked: null,
      );

      // Act
      await service.saveServer(server);

      // Assert
      final savedServer = service.getServer('1');
      expect(savedServer!.lastChecked, isNull);
    });

    test('should handle host with empty labels', () async {
      // Arrange
      final host = HostModel(
        id: '1',
        serverId: 'server1',
        name: 'Host',
        instance: 'localhost:9100',
        labels: {},
      );

      // Act
      await service.saveHost(host);

      // Assert
      final savedHost = service.getHost('1');
      expect(savedHost!.labels, isEmpty);
    });

    test('should handle complex metrics data', () async {
      // Arrange
      final complexData = {
        'nested': {
          'value': 123,
          'list': [1, 2, 3],
        },
        'string': 'test',
        'number': 45.67,
        'bool': true,
      };

      // Act
      await service.cacheMetrics('complex_key', complexData);

      // Assert
      final cached = service.getCachedMetrics('complex_key');
      expect(cached, isNotNull);
      expect(cached!['string'], 'test');
      expect(cached['number'], 45.67);
      expect(cached['bool'], true);
    });
  });
}
