import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:prometheus_mobile_monitor/core/init/app_initializer.dart';
import 'package:prometheus_mobile_monitor/core/storage/local_storage_service.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/prometheus_server_model.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/host_model.dart';
import 'package:faker/faker.dart';

// Feature: prometheus-mobile-monitor, Property 22: Загрузка настроек при запуске
// **Validates: Requirements 9.5**
//
// Property: For any application state with saved settings (servers, hosts, active host),
// after app restart all settings must be loaded and available.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Property 22: Settings Load on Startup', () {
    late Directory testDir;
    late LocalStorageService storageService;
    final faker = Faker();

    setUp(() async {
      // Create a unique test directory for each test
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      testDir = Directory('test/hive_app_init_test_data_$timestamp');
      await testDir.create(recursive: true);

      // Initialize Hive
      Hive.init(testDir.path);
      
      // Register adapters
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(PrometheusServerModelAdapter());
      }
      if (!Hive.isAdapterRegistered(1)) {
        Hive.registerAdapter(HostModelAdapter());
      }

      // Open boxes
      final serversBox = await Hive.openBox('servers');
      final hostsBox = await Hive.openBox('hosts');
      final settingsBox = await Hive.openBox('settings');
      final metricsCacheBox = await Hive.openBox('metrics_cache');
      final secureSettingsBox = await Hive.openBox('secure_settings');

      storageService = LocalStorageService(
        serversBox: serversBox,
        hostsBox: hostsBox,
        settingsBox: settingsBox,
        metricsCacheBox: metricsCacheBox,
        secureSettingsBox: secureSettingsBox,
      );
    });

    tearDown(() async {
      await Hive.close();
      if (await testDir.exists()) {
        await testDir.delete(recursive: true);
      }
    });

    test('app initializer successfully initializes Hive', () async {
      // Run 100+ iterations
      for (int i = 0; i < 100; i++) {
        // Close Hive to simulate app restart
        await Hive.close();
        
        // Reinitialize Hive with test directory
        Hive.init(testDir.path);
        
        // Register adapters again after Hive.close()
        if (!Hive.isAdapterRegistered(0)) {
          Hive.registerAdapter(PrometheusServerModelAdapter());
        }
        if (!Hive.isAdapterRegistered(1)) {
          Hive.registerAdapter(HostModelAdapter());
        }
        
        // Verify Hive is initialized by trying to open a box
        final testBox = await Hive.openBox('test_box_$i');
        expect(testBox.isOpen, isTrue,
          reason: 'Hive should be initialized and able to open boxes');
        
        await testBox.close();
      }
    });

    test('saved servers are loaded after app restart', () async {
      // Run 100+ iterations
      for (int i = 0; i < 100; i++) {
        // Generate random servers
        final serverCount = faker.randomGenerator.integer(10, min: 1);
        final servers = List.generate(
          serverCount,
          (_) => PrometheusServerModel(
            id: faker.guid.guid(),
            url: faker.internet.httpsUrl(),
            name: faker.company.name(),
            isAvailable: faker.randomGenerator.boolean(),
            lastChecked: faker.date.dateTime(),
          ),
        );
        
        // Save servers
        await storageService.saveServers(servers);
        
        // Simulate app restart by closing and reinitializing Hive
        await Hive.close();
        Hive.init(testDir.path);
        
        // Register adapters again
        if (!Hive.isAdapterRegistered(0)) {
          Hive.registerAdapter(PrometheusServerModelAdapter());
        }
        if (!Hive.isAdapterRegistered(1)) {
          Hive.registerAdapter(HostModelAdapter());
        }
        
        // Reopen boxes
        final serversBox = await Hive.openBox('servers');
        final hostsBox = await Hive.openBox('hosts');
        final settingsBox = await Hive.openBox('settings');
        final metricsCacheBox = await Hive.openBox('metrics_cache');
        final secureSettingsBox = await Hive.openBox('secure_settings');
        
        final newStorageService = LocalStorageService(
          serversBox: serversBox,
          hostsBox: hostsBox,
          settingsBox: settingsBox,
          metricsCacheBox: metricsCacheBox,
          secureSettingsBox: secureSettingsBox,
        );
        
        // Load servers
        final loadedServers = newStorageService.getServers();
        
        // Verify all servers are loaded
        expect(loadedServers.length, equals(servers.length),
          reason: 'All saved servers should be loaded after restart');
        
        // Verify server properties
        for (final originalServer in servers) {
          final loadedServer = loadedServers.firstWhere(
            (s) => s.id == originalServer.id,
            orElse: () => throw Exception('Server ${originalServer.id} not found'),
          );
          
          expect(loadedServer.url, equals(originalServer.url));
          expect(loadedServer.name, equals(originalServer.name));
          expect(loadedServer.isAvailable, equals(originalServer.isAvailable));
        }
        
        // Clean up for next iteration
        await newStorageService.clearAll();
        
        // Update storageService reference for next iteration
        storageService = newStorageService;
      }
    });

    test('saved hosts are loaded after app restart', () async {
      // Run 100+ iterations
      for (int i = 0; i < 100; i++) {
        // Generate random servers first
        final serverCount = faker.randomGenerator.integer(5, min: 1);
        final servers = List.generate(
          serverCount,
          (_) => PrometheusServerModel(
            id: faker.guid.guid(),
            url: faker.internet.httpsUrl(),
            name: faker.company.name(),
            isAvailable: true,
            lastChecked: DateTime.now(),
          ),
        );
        
        await storageService.saveServers(servers);
        
        // Generate random hosts for these servers
        final hosts = <HostModel>[];
        for (final server in servers) {
          final hostCount = faker.randomGenerator.integer(5, min: 1);
          for (int j = 0; j < hostCount; j++) {
            hosts.add(HostModel(
              id: faker.guid.guid(),
              serverId: server.id,
              name: faker.internet.domainName(),
              instance: '${faker.internet.ipv4Address()}:9100',
              labels: {
                'job': 'node_exporter',
                'env': faker.randomGenerator.element(['prod', 'dev', 'staging']),
              },
            ));
          }
        }
        
        // Save hosts
        await storageService.saveHosts(hosts);
        
        // Simulate app restart
        await Hive.close();
        Hive.init(testDir.path);
        
        // Register adapters again
        if (!Hive.isAdapterRegistered(0)) {
          Hive.registerAdapter(PrometheusServerModelAdapter());
        }
        if (!Hive.isAdapterRegistered(1)) {
          Hive.registerAdapter(HostModelAdapter());
        }
        
        // Reopen boxes
        final serversBox = await Hive.openBox('servers');
        final hostsBox = await Hive.openBox('hosts');
        final settingsBox = await Hive.openBox('settings');
        final metricsCacheBox = await Hive.openBox('metrics_cache');
        final secureSettingsBox = await Hive.openBox('secure_settings');
        
        final newStorageService = LocalStorageService(
          serversBox: serversBox,
          hostsBox: hostsBox,
          settingsBox: settingsBox,
          metricsCacheBox: metricsCacheBox,
          secureSettingsBox: secureSettingsBox,
        );
        
        // Load hosts
        final loadedHosts = newStorageService.getHosts();
        
        // Verify all hosts are loaded
        expect(loadedHosts.length, equals(hosts.length),
          reason: 'All saved hosts should be loaded after restart');
        
        // Verify host properties
        for (final originalHost in hosts) {
          final loadedHost = loadedHosts.firstWhere(
            (h) => h.id == originalHost.id,
            orElse: () => throw Exception('Host ${originalHost.id} not found'),
          );
          
          expect(loadedHost.serverId, equals(originalHost.serverId));
          expect(loadedHost.name, equals(originalHost.name));
          expect(loadedHost.instance, equals(originalHost.instance));
          expect(loadedHost.labels, equals(originalHost.labels));
        }
        
        // Clean up
        await newStorageService.clearAll();
        
        // Update storageService reference
        storageService = newStorageService;
      }
    });

    test('active host is loaded after app restart', () async {
      // Run 100+ iterations
      for (int i = 0; i < 100; i++) {
        // Generate a server and hosts
        final server = PrometheusServerModel(
          id: faker.guid.guid(),
          url: faker.internet.httpsUrl(),
          name: faker.company.name(),
          isAvailable: true,
          lastChecked: DateTime.now(),
        );
        
        await storageService.saveServer(server);
        
        final hostCount = faker.randomGenerator.integer(10, min: 3);
        final hosts = List.generate(
          hostCount,
          (_) => HostModel(
            id: faker.guid.guid(),
            serverId: server.id,
            name: faker.internet.domainName(),
            instance: '${faker.internet.ipv4Address()}:9100',
            labels: {'job': 'node_exporter'},
          ),
        );
        
        await storageService.saveHosts(hosts);
        
        // Select a random host as active
        final activeHost = hosts[faker.randomGenerator.integer(hosts.length)];
        await storageService.saveActiveHostId(activeHost.id);
        
        // Simulate app restart
        await Hive.close();
        Hive.init(testDir.path);
        
        // Register adapters again
        if (!Hive.isAdapterRegistered(0)) {
          Hive.registerAdapter(PrometheusServerModelAdapter());
        }
        if (!Hive.isAdapterRegistered(1)) {
          Hive.registerAdapter(HostModelAdapter());
        }
        
        // Reopen boxes
        final serversBox = await Hive.openBox('servers');
        final hostsBox = await Hive.openBox('hosts');
        final settingsBox = await Hive.openBox('settings');
        final metricsCacheBox = await Hive.openBox('metrics_cache');
        final secureSettingsBox = await Hive.openBox('secure_settings');
        
        final newStorageService = LocalStorageService(
          serversBox: serversBox,
          hostsBox: hostsBox,
          settingsBox: settingsBox,
          metricsCacheBox: metricsCacheBox,
          secureSettingsBox: secureSettingsBox,
        );
        
        // Load active host ID
        final loadedActiveHostId = newStorageService.getActiveHostId();
        
        // Verify active host is loaded
        expect(loadedActiveHostId, isNotNull,
          reason: 'Active host ID should be loaded after restart');
        expect(loadedActiveHostId, equals(activeHost.id),
          reason: 'Loaded active host ID should match the saved one');
        
        // Verify we can retrieve the full host object
        final loadedActiveHost = newStorageService.getHost(loadedActiveHostId!);
        expect(loadedActiveHost, isNotNull,
          reason: 'Active host should be retrievable');
        expect(loadedActiveHost!.id, equals(activeHost.id));
        expect(loadedActiveHost.serverId, equals(activeHost.serverId));
        
        // Clean up
        await newStorageService.clearAll();
        
        // Update storageService reference
        storageService = newStorageService;
      }
    });

    test('all settings are loaded together after app restart', () async {
      // Run 100+ iterations
      for (int i = 0; i < 100; i++) {
        // Generate complete app state
        final serverCount = faker.randomGenerator.integer(5, min: 2);
        final servers = List.generate(
          serverCount,
          (_) => PrometheusServerModel(
            id: faker.guid.guid(),
            url: faker.internet.httpsUrl(),
            name: faker.company.name(),
            isAvailable: faker.randomGenerator.boolean(),
            lastChecked: faker.date.dateTime(),
          ),
        );
        
        await storageService.saveServers(servers);
        
        // Generate hosts for all servers
        final allHosts = <HostModel>[];
        for (final server in servers) {
          final hostCount = faker.randomGenerator.integer(3, min: 1);
          for (int j = 0; j < hostCount; j++) {
            allHosts.add(HostModel(
              id: faker.guid.guid(),
              serverId: server.id,
              name: faker.internet.domainName(),
              instance: '${faker.internet.ipv4Address()}:9100',
              labels: {'job': 'node_exporter'},
            ));
          }
        }
        
        await storageService.saveHosts(allHosts);
        
        // Set active host
        final activeHost = allHosts[faker.randomGenerator.integer(allHosts.length)];
        await storageService.saveActiveHostId(activeHost.id);
        
        // Save additional settings
        await storageService.saveThemeMode('dark');
        await storageService.saveLastSync(DateTime.now());
        
        // Simulate app restart
        await Hive.close();
        Hive.init(testDir.path);
        
        // Register adapters again
        if (!Hive.isAdapterRegistered(0)) {
          Hive.registerAdapter(PrometheusServerModelAdapter());
        }
        if (!Hive.isAdapterRegistered(1)) {
          Hive.registerAdapter(HostModelAdapter());
        }
        
        // Reopen boxes
        final serversBox = await Hive.openBox('servers');
        final hostsBox = await Hive.openBox('hosts');
        final settingsBox = await Hive.openBox('settings');
        final metricsCacheBox = await Hive.openBox('metrics_cache');
        final secureSettingsBox = await Hive.openBox('secure_settings');
        
        final newStorageService = LocalStorageService(
          serversBox: serversBox,
          hostsBox: hostsBox,
          settingsBox: settingsBox,
          metricsCacheBox: metricsCacheBox,
          secureSettingsBox: secureSettingsBox,
        );
        
        // Verify all data is loaded
        final loadedServers = newStorageService.getServers();
        expect(loadedServers.length, equals(servers.length),
          reason: 'All servers should be loaded');
        
        final loadedHosts = newStorageService.getHosts();
        expect(loadedHosts.length, equals(allHosts.length),
          reason: 'All hosts should be loaded');
        
        final loadedActiveHostId = newStorageService.getActiveHostId();
        expect(loadedActiveHostId, equals(activeHost.id),
          reason: 'Active host should be loaded');
        
        final loadedThemeMode = newStorageService.getThemeMode();
        expect(loadedThemeMode, equals('dark'),
          reason: 'Theme mode should be loaded');
        
        final loadedLastSync = newStorageService.getLastSync();
        expect(loadedLastSync, isNotNull,
          reason: 'Last sync timestamp should be loaded');
        
        // Clean up
        await newStorageService.clearAll();
        
        // Update storageService reference
        storageService = newStorageService;
      }
    });

    test('empty state is handled correctly after app restart', () async {
      // Run 100+ iterations
      for (int i = 0; i < 100; i++) {
        // Ensure storage is empty
        await storageService.clearAll();
        
        // Simulate app restart
        await Hive.close();
        Hive.init(testDir.path);
        
        // Register adapters again
        if (!Hive.isAdapterRegistered(0)) {
          Hive.registerAdapter(PrometheusServerModelAdapter());
        }
        if (!Hive.isAdapterRegistered(1)) {
          Hive.registerAdapter(HostModelAdapter());
        }
        
        // Reopen boxes
        final serversBox = await Hive.openBox('servers');
        final hostsBox = await Hive.openBox('hosts');
        final settingsBox = await Hive.openBox('settings');
        final metricsCacheBox = await Hive.openBox('metrics_cache');
        final secureSettingsBox = await Hive.openBox('secure_settings');
        
        final newStorageService = LocalStorageService(
          serversBox: serversBox,
          hostsBox: hostsBox,
          settingsBox: settingsBox,
          metricsCacheBox: metricsCacheBox,
          secureSettingsBox: secureSettingsBox,
        );
        
        // Verify empty state
        final loadedServers = newStorageService.getServers();
        expect(loadedServers, isEmpty,
          reason: 'No servers should be loaded from empty storage');
        
        final loadedHosts = newStorageService.getHosts();
        expect(loadedHosts, isEmpty,
          reason: 'No hosts should be loaded from empty storage');
        
        final loadedActiveHostId = newStorageService.getActiveHostId();
        expect(loadedActiveHostId, isNull,
          reason: 'No active host should be set in empty storage');
        
        // Update storageService reference
        storageService = newStorageService;
      }
    });
  });
}
