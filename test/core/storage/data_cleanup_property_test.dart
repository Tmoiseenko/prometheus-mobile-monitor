import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:prometheus_mobile_monitor/core/security/encryption_service.dart';
import 'package:prometheus_mobile_monitor/core/storage/hive_service.dart';
import 'package:prometheus_mobile_monitor/core/storage/local_storage_service.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/prometheus_server_model.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/host_model.dart';
import 'package:faker/faker.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';

import '../storage/encryption_property_test.mocks.dart';

// Feature: prometheus-mobile-monitor, Property 24: Очистка данных при выходе
// **Validates: Requirements 9.7**
//
// Property: For any application state, after performing sign out operation,
// all local data (servers, hosts, cache, tokens) must be deleted from storage.

@GenerateMocks([FlutterSecureStorage])
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Property 24: Data Cleanup on Sign Out', () {
    late Directory testDir;
    late EncryptionService encryptionService;
    late LocalStorageService storageService;
    late MockFlutterSecureStorage mockSecureStorage;
    final faker = Faker();
    
    // Store the encryption key in memory for the mock
    String? storedEncryptionKey;

    setUp(() async {
      // Create a unique test directory for each test
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      testDir = Directory('test/hive_cleanup_test_data_$timestamp');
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

      // Create mock secure storage
      mockSecureStorage = MockFlutterSecureStorage();
      
      // Setup mock behavior
      when(mockSecureStorage.read(key: anyNamed('key'))).thenAnswer((_) async => storedEncryptionKey);
      when(mockSecureStorage.write(key: anyNamed('key'), value: anyNamed('value')))
          .thenAnswer((invocation) async {
        storedEncryptionKey = invocation.namedArguments[const Symbol('value')] as String?;
      });
      when(mockSecureStorage.delete(key: anyNamed('key'))).thenAnswer((_) async {
        storedEncryptionKey = null;
      });

      // Create encryption service with mock
      encryptionService = EncryptionService(secureStorage: mockSecureStorage);
      
      // Get encryption key
      final encryptionKey = await encryptionService.getEncryptionKey();
      
      // Open boxes with encryption
      final serversBox = await Hive.openBox('servers');
      final hostsBox = await Hive.openBox('hosts');
      final settingsBox = await Hive.openBox('settings', 
        encryptionCipher: HiveAesCipher(encryptionKey));
      final metricsCacheBox = await Hive.openBox('metrics_cache');
      final secureSettingsBox = await Hive.openBox('secure_settings',
        encryptionCipher: HiveAesCipher(encryptionKey));

      storageService = LocalStorageService(
        serversBox: serversBox,
        hostsBox: hostsBox,
        settingsBox: settingsBox,
        metricsCacheBox: metricsCacheBox,
        secureSettingsBox: secureSettingsBox,
        encryptionService: encryptionService,
      );
    });

    tearDown() async {
      await Hive.close();
      if (await testDir.exists()) {
        await testDir.delete(recursive: true);
      }
      storedEncryptionKey = null;
    });

    test('all data is cleared after sign out', () async {
      // Run 100+ iterations
      for (int i = 0; i < 100; i++) {
        // Create random data
        final servers = List.generate(
          faker.randomGenerator.integer(10, min: 1),
          (_) => PrometheusServerModel(
            id: faker.guid.guid(),
            url: faker.internet.httpsUrl(),
            name: faker.company.name(),
            isAvailable: faker.randomGenerator.boolean(),
            lastChecked: faker.date.dateTime(),
          ),
        );
        
        final hosts = List.generate(
          faker.randomGenerator.integer(10, min: 1),
          (_) => HostModel(
            id: faker.guid.guid(),
            serverId: servers.first.id,
            name: faker.internet.domainName(),
            instance: faker.internet.ipv4Address(),
            labels: {'job': faker.job.title()},
          ),
        );
        
        final authToken = faker.guid.guid();
        final activeHostId = hosts.first.id;
        
        // Save all data
        await storageService.saveServers(servers);
        await storageService.saveHosts(hosts);
        await storageService.saveAuthToken(authToken);
        await storageService.saveActiveHostId(activeHostId);
        await storageService.cacheMetrics('test_key', {'value': 123});
        
        // Verify data exists
        expect(storageService.getServers().length, equals(servers.length));
        expect(storageService.getHosts().length, equals(hosts.length));
        expect(storageService.getAuthToken(), equals(authToken));
        expect(storageService.getActiveHostId(), equals(activeHostId));
        expect(storageService.getCachedMetrics('test_key'), isNotNull);
        
        // Perform sign out (clear all data)
        await HiveService.deleteAll();
        
        // Re-initialize Hive and storage service
        await Hive.initFlutter(testDir.path);
        
        // Register adapters again
        if (!Hive.isAdapterRegistered(0)) {
          Hive.registerAdapter(PrometheusServerModelAdapter());
        }
        if (!Hive.isAdapterRegistered(1)) {
          Hive.registerAdapter(HostModelAdapter());
        }
        
        // Get new encryption key
        final newEncryptionKey = await encryptionService.getEncryptionKey();
        
        // Open boxes again
        final newServersBox = await Hive.openBox('servers');
        final newHostsBox = await Hive.openBox('hosts');
        final newSettingsBox = await Hive.openBox('settings',
          encryptionCipher: HiveAesCipher(newEncryptionKey));
        final newMetricsCacheBox = await Hive.openBox('metrics_cache');
        final newSecureSettingsBox = await Hive.openBox('secure_settings',
          encryptionCipher: HiveAesCipher(newEncryptionKey));
        
        final newStorageService = LocalStorageService(
          serversBox: newServersBox,
          hostsBox: newHostsBox,
          settingsBox: newSettingsBox,
          metricsCacheBox: newMetricsCacheBox,
          secureSettingsBox: newSecureSettingsBox,
          encryptionService: encryptionService,
        );
        
        // Verify all data is cleared
        expect(newStorageService.getServers(), isEmpty,
          reason: 'All servers should be deleted after sign out');
        expect(newStorageService.getHosts(), isEmpty,
          reason: 'All hosts should be deleted after sign out');
        expect(newStorageService.getAuthToken(), isNull,
          reason: 'Auth token should be deleted after sign out');
        expect(newStorageService.getActiveHostId(), isNull,
          reason: 'Active host ID should be deleted after sign out');
        expect(newStorageService.getCachedMetrics('test_key'), isNull,
          reason: 'Metrics cache should be deleted after sign out');
        
        // Update storage service reference for next iteration
        storageService = newStorageService;
      }
    });

    test('encryption key is deleted after sign out', () async {
      // Run 100+ iterations
      for (int i = 0; i < 100; i++) {
        // Verify encryption key exists
        final hasKeyBefore = await encryptionService.hasEncryptionKey();
        expect(hasKeyBefore, isTrue,
          reason: 'Encryption key should exist before sign out');
        
        // Perform sign out (clear all data including encryption key)
        await HiveService.deleteAll();
        
        // Verify encryption key is deleted
        final hasKeyAfter = await encryptionService.hasEncryptionKey();
        expect(hasKeyAfter, isFalse,
          reason: 'Encryption key should be deleted after sign out');
        
        // Re-initialize for next iteration
        await Hive.initFlutter(testDir.path);
        
        // Register adapters again
        if (!Hive.isAdapterRegistered(0)) {
          Hive.registerAdapter(PrometheusServerModelAdapter());
        }
        if (!Hive.isAdapterRegistered(1)) {
          Hive.registerAdapter(HostModelAdapter());
        }
        
        // Get new encryption key for next iteration
        final newEncryptionKey = await encryptionService.getEncryptionKey();
        
        // Open boxes again
        await Hive.openBox('servers');
        await Hive.openBox('hosts');
        await Hive.openBox('settings',
          encryptionCipher: HiveAesCipher(newEncryptionKey));
        await Hive.openBox('metrics_cache');
        await Hive.openBox('secure_settings',
          encryptionCipher: HiveAesCipher(newEncryptionKey));
      }
    });

    test('no data persists across sign out cycles', () async {
      // Run multiple sign in/sign out cycles
      for (int cycle = 0; cycle < 50; cycle++) {
        // Create and save data
        final servers = List.generate(
          faker.randomGenerator.integer(5, min: 1),
          (_) => PrometheusServerModel(
            id: faker.guid.guid(),
            url: faker.internet.httpsUrl(),
            name: faker.company.name(),
            isAvailable: faker.randomGenerator.boolean(),
            lastChecked: faker.date.dateTime(),
          ),
        );
        
        await storageService.saveServers(servers);
        await storageService.saveAuthToken(faker.guid.guid());
        
        // Verify data exists
        expect(storageService.getServers(), isNotEmpty);
        expect(storageService.getAuthToken(), isNotNull);
        
        // Sign out
        await HiveService.deleteAll();
        
        // Re-initialize
        await Hive.initFlutter(testDir.path);
        
        if (!Hive.isAdapterRegistered(0)) {
          Hive.registerAdapter(PrometheusServerModelAdapter());
        }
        if (!Hive.isAdapterRegistered(1)) {
          Hive.registerAdapter(HostModelAdapter());
        }
        
        final newEncryptionKey = await encryptionService.getEncryptionKey();
        
        final newServersBox = await Hive.openBox('servers');
        final newHostsBox = await Hive.openBox('hosts');
        final newSettingsBox = await Hive.openBox('settings',
          encryptionCipher: HiveAesCipher(newEncryptionKey));
        final newMetricsCacheBox = await Hive.openBox('metrics_cache');
        final newSecureSettingsBox = await Hive.openBox('secure_settings',
          encryptionCipher: HiveAesCipher(newEncryptionKey));
        
        storageService = LocalStorageService(
          serversBox: newServersBox,
          hostsBox: newHostsBox,
          settingsBox: newSettingsBox,
          metricsCacheBox: newMetricsCacheBox,
          secureSettingsBox: newSecureSettingsBox,
          encryptionService: encryptionService,
        );
        
        // Verify no data from previous cycle
        expect(storageService.getServers(), isEmpty,
          reason: 'No servers should persist from previous cycle');
        expect(storageService.getAuthToken(), isNull,
          reason: 'No auth token should persist from previous cycle');
      }
    });
  });
}
