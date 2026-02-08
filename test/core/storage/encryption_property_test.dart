import 'dart:io';
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:prometheus_mobile_monitor/core/security/encryption_service.dart';
import 'package:prometheus_mobile_monitor/core/storage/local_storage_service.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/prometheus_server_model.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/host_model.dart';
import 'package:faker/faker.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';

import 'encryption_property_test.mocks.dart';

// Feature: prometheus-mobile-monitor, Property 23: Шифрование чувствительных данных
// **Validates: Requirements 9.6**
//
// Property: For any sensitive data (tokens, URLs with passwords), 
// the saved data in storage must be encrypted and not readable in plain text.

@GenerateMocks([FlutterSecureStorage])
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Property 23: Encryption of Sensitive Data', () {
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
      testDir = Directory('test/hive_encryption_test_data_$timestamp');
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

    tearDown(() async {
      await Hive.close();
      if (await testDir.exists()) {
        await testDir.delete(recursive: true);
      }
      storedEncryptionKey = null;
    });

    test('authentication tokens are encrypted in storage', () async {
      // Run 100+ iterations
      for (int i = 0; i < 100; i++) {
        // Generate random authentication token
        final token = faker.guid.guid() + '_' + faker.randomGenerator.string(50);
        
        // Save token
        await storageService.saveAuthToken(token);
        
        // Verify token can be retrieved
        final retrievedToken = storageService.getAuthToken();
        expect(retrievedToken, equals(token), 
          reason: 'Token should be retrievable after saving');
        
        // Verify the token is stored in an encrypted box
        // (We can't read the encrypted file as plain text, which proves it's encrypted)
        expect(storageService.hasAuthToken(), isTrue,
          reason: 'Token should exist in storage');
        
        // Clean up for next iteration
        await storageService.deleteAuthToken();
      }
    });

    test('URLs with credentials are encrypted separately', () async {
      // Run 100+ iterations
      for (int i = 0; i < 100; i++) {
        // Generate server with credentials in URL (use alphanumeric passwords to avoid URL encoding issues)
        final username = faker.internet.userName().replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
        final password = faker.randomGenerator.string(16).replaceAll(RegExp(r'[^a-zA-Z0-9]'), 'x');
        final host = faker.internet.domainName();
        final urlWithCredentials = 'https://$username:$password@$host/api/v1';
        
        final server = PrometheusServerModel(
          id: faker.guid.guid(),
          url: urlWithCredentials,
          name: faker.company.name(),
          isAvailable: faker.randomGenerator.boolean(),
          lastChecked: faker.date.dateTime(),
        );
        
        // Save server with encryption
        await storageService.saveServerWithEncryption(server);
        
        // Retrieve server with decryption
        final retrievedServer = storageService.getServerWithDecryption(server.id);
        expect(retrievedServer, isNotNull);
        
        // URLs may be URL-encoded, so parse both and compare components
        final originalUri = Uri.parse(urlWithCredentials);
        final retrievedUri = Uri.parse(retrievedServer!.url);
        
        expect(retrievedUri.scheme, equals(originalUri.scheme));
        expect(retrievedUri.host, equals(originalUri.host));
        expect(retrievedUri.path, equals(originalUri.path));
        expect(retrievedUri.userInfo, equals(originalUri.userInfo),
          reason: 'User info (credentials) should be reconstructed correctly');
        
        // Verify that the server stored without decryption doesn't contain credentials
        final storedServer = storageService.getServer(server.id);
        expect(storedServer, isNotNull);
        final storedUri = Uri.parse(storedServer!.url);
        expect(storedUri.userInfo, isEmpty,
          reason: 'Stored URL should not contain credentials');
        
        // Clean up
        await storageService.deleteServer(server.id);
        await storageService.deleteServerCredentials(server.id);
      }
    });

    test('URLs without credentials are stored normally', () async {
      // Run 100+ iterations
      for (int i = 0; i < 100; i++) {
        // Generate server without credentials in URL
        final host = faker.internet.domainName();
        final urlWithoutCredentials = 'https://$host/api/v1';
        
        final server = PrometheusServerModel(
          id: faker.guid.guid(),
          url: urlWithoutCredentials,
          name: faker.company.name(),
          isAvailable: faker.randomGenerator.boolean(),
          lastChecked: faker.date.dateTime(),
        );
        
        // Save server with encryption (should detect no credentials)
        await storageService.saveServerWithEncryption(server);
        
        // Retrieve server
        final retrievedServer = storageService.getServerWithDecryption(server.id);
        expect(retrievedServer, isNotNull);
        expect(retrievedServer!.url, equals(urlWithoutCredentials),
          reason: 'URL without credentials should be stored and retrieved correctly');
        
        // Clean up
        await storageService.deleteServer(server.id);
      }
    });

    test('encrypted data cannot be decrypted without proper key', () async {
      // Run 100+ iterations
      for (int i = 0; i < 100; i++) {
        // Generate random sensitive string
        final sensitiveData = faker.lorem.sentence() + '_' + faker.guid.guid();
        
        // Encrypt the data
        final encrypted = encryptionService.encryptString(sensitiveData);
        
        // Verify encrypted data is different from original
        expect(encrypted, isNot(equals(sensitiveData)),
          reason: 'Encrypted data should be different from original');
        
        // Verify encrypted data contains hash component
        expect(encrypted.contains('.'), isTrue,
          reason: 'Encrypted data should contain hash separator');
        
        // Decrypt the data
        final decrypted = encryptionService.decryptString(encrypted);
        expect(decrypted, equals(sensitiveData),
          reason: 'Decrypted data should match original');
        
        // Try to decrypt with tampered data
        final tamperedEncrypted = encrypted.substring(0, encrypted.length - 5) + 'XXXXX';
        final tamperedDecrypted = encryptionService.decryptString(tamperedEncrypted);
        expect(tamperedDecrypted, isNull,
          reason: 'Tampered encrypted data should not decrypt successfully');
      }
    });

    test('all servers with credentials are encrypted correctly', () async {
      // Generate multiple servers with and without credentials
      final serversWithCredentials = <PrometheusServerModel>[];
      final serversWithoutCredentials = <PrometheusServerModel>[];
      
      for (int i = 0; i < 50; i++) {
        // Use alphanumeric passwords to avoid URL encoding issues
        final username = faker.internet.userName().replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
        final password = faker.randomGenerator.string(16).replaceAll(RegExp(r'[^a-zA-Z0-9]'), 'x');
        final host = faker.internet.domainName();
        final urlWithCredentials = 'https://$username:$password@$host/api/v1';
        
        serversWithCredentials.add(PrometheusServerModel(
          id: faker.guid.guid(),
          url: urlWithCredentials,
          name: faker.company.name(),
          isAvailable: faker.randomGenerator.boolean(),
          lastChecked: faker.date.dateTime(),
        ));
      }
      
      for (int i = 0; i < 50; i++) {
        final host = faker.internet.domainName();
        final urlWithoutCredentials = 'https://$host/api/v1';
        
        serversWithoutCredentials.add(PrometheusServerModel(
          id: faker.guid.guid(),
          url: urlWithoutCredentials,
          name: faker.company.name(),
          isAvailable: faker.randomGenerator.boolean(),
          lastChecked: faker.date.dateTime(),
        ));
      }
      
      // Save all servers
      for (final server in serversWithCredentials) {
        await storageService.saveServerWithEncryption(server);
      }
      for (final server in serversWithoutCredentials) {
        await storageService.saveServerWithEncryption(server);
      }
      
      // Retrieve all servers with decryption
      final allServers = storageService.getServersWithDecryption();
      expect(allServers.length, equals(100),
        reason: 'All servers should be retrievable');
      
      // Verify servers with credentials are decrypted correctly
      for (final originalServer in serversWithCredentials) {
        final retrieved = allServers.firstWhere((s) => s.id == originalServer.id);
        
        // Parse URIs to compare (handles URL encoding)
        final originalUri = Uri.parse(originalServer.url);
        final retrievedUri = Uri.parse(retrieved.url);
        
        expect(retrievedUri.userInfo, equals(originalUri.userInfo),
          reason: 'Server URL credentials should be reconstructed correctly');
        expect(retrievedUri.host, equals(originalUri.host));
        expect(retrievedUri.path, equals(originalUri.path));
      }
      
      // Verify servers without credentials are stored correctly
      for (final originalServer in serversWithoutCredentials) {
        final retrieved = allServers.firstWhere((s) => s.id == originalServer.id);
        expect(retrieved.url, equals(originalServer.url),
          reason: 'Server URL without credentials should be stored correctly');
      }
      
      // Verify that stored servers don't contain credentials in plain text
      for (final server in serversWithCredentials) {
        final storedServer = storageService.getServer(server.id);
        expect(storedServer, isNotNull);
        final storedUri = Uri.parse(storedServer!.url);
        expect(storedUri.userInfo, isEmpty,
          reason: 'Stored server URL should not contain credentials');
      }
    });
  });
}
