import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/prometheus_server_model.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/host_model.dart';

void main() {
  group('Hive TypeAdapters', () {
    late Box testBox;

    setUp(() async {
      // Initialize Hive for testing
      Hive.init('test');
      
      // Register adapters
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(PrometheusServerModelAdapter());
      }
      if (!Hive.isAdapterRegistered(1)) {
        Hive.registerAdapter(HostModelAdapter());
      }
      
      // Open a test box
      testBox = await Hive.openBox('test_box');
    });

    tearDown(() async {
      // Clean up
      await testBox.clear();
      await testBox.close();
      await Hive.deleteBoxFromDisk('test_box');
    });

    group('PrometheusServerModel Hive Adapter', () {
      test('should save and retrieve PrometheusServerModel from Hive', () async {
        // Arrange
        final server = PrometheusServerModel(
          id: 'server-id-123',
          url: 'https://prometheus.example.com',
          name: 'Test Server',
          isAvailable: true,
          lastChecked: DateTime(2024, 1, 15, 10, 30, 0),
        );

        // Act - Save to Hive
        await testBox.put('server1', server);
        
        // Act - Retrieve from Hive
        final retrieved = testBox.get('server1') as PrometheusServerModel;

        // Assert
        expect(retrieved, isA<PrometheusServerModel>());
        expect(retrieved.id, equals(server.id));
        expect(retrieved.url, equals(server.url));
        expect(retrieved.name, equals(server.name));
        expect(retrieved.isAvailable, equals(server.isAvailable));
        expect(retrieved.lastChecked, equals(server.lastChecked));
      });

      test('should save and retrieve PrometheusServerModel with null lastChecked', () async {
        // Arrange
        const server = PrometheusServerModel(
          id: 'server-id-456',
          url: 'https://prometheus2.example.com',
          name: 'Test Server 2',
          isAvailable: false,
          lastChecked: null,
        );

        // Act
        await testBox.put('server2', server);
        final retrieved = testBox.get('server2') as PrometheusServerModel;

        // Assert
        expect(retrieved.id, equals(server.id));
        expect(retrieved.url, equals(server.url));
        expect(retrieved.name, equals(server.name));
        expect(retrieved.isAvailable, equals(server.isAvailable));
        expect(retrieved.lastChecked, isNull);
      });

      test('should save and retrieve multiple PrometheusServerModels', () async {
        // Arrange
        final server1 = PrometheusServerModel(
          id: 'server-1',
          url: 'https://server1.example.com',
          name: 'Server 1',
          isAvailable: true,
          lastChecked: DateTime(2024, 1, 15),
        );

        final server2 = PrometheusServerModel(
          id: 'server-2',
          url: 'https://server2.example.com',
          name: 'Server 2',
          isAvailable: false,
          lastChecked: DateTime(2024, 1, 16),
        );

        // Act
        await testBox.put('server1', server1);
        await testBox.put('server2', server2);
        
        final retrieved1 = testBox.get('server1') as PrometheusServerModel;
        final retrieved2 = testBox.get('server2') as PrometheusServerModel;

        // Assert
        expect(retrieved1.id, equals(server1.id));
        expect(retrieved1.name, equals(server1.name));
        expect(retrieved2.id, equals(server2.id));
        expect(retrieved2.name, equals(server2.name));
      });
    });

    group('HostModel Hive Adapter', () {
      test('should save and retrieve HostModel from Hive', () async {
        // Arrange
        const host = HostModel(
          id: 'host-id-123',
          serverId: 'server-id-456',
          name: 'web-server-01',
          instance: 'localhost:9100',
          labels: {
            'job': 'node_exporter',
            'env': 'production',
          },
        );

        // Act - Save to Hive
        await testBox.put('host1', host);
        
        // Act - Retrieve from Hive
        final retrieved = testBox.get('host1') as HostModel;

        // Assert
        expect(retrieved, isA<HostModel>());
        expect(retrieved.id, equals(host.id));
        expect(retrieved.serverId, equals(host.serverId));
        expect(retrieved.name, equals(host.name));
        expect(retrieved.instance, equals(host.instance));
        expect(retrieved.labels, equals(host.labels));
        expect(retrieved.labels['job'], equals('node_exporter'));
        expect(retrieved.labels['env'], equals('production'));
      });

      test('should save and retrieve HostModel with empty labels', () async {
        // Arrange
        const host = HostModel(
          id: 'host-id-789',
          serverId: 'server-id-456',
          name: 'db-server-01',
          instance: 'localhost:9101',
          labels: {},
        );

        // Act
        await testBox.put('host2', host);
        final retrieved = testBox.get('host2') as HostModel;

        // Assert
        expect(retrieved.id, equals(host.id));
        expect(retrieved.serverId, equals(host.serverId));
        expect(retrieved.name, equals(host.name));
        expect(retrieved.instance, equals(host.instance));
        expect(retrieved.labels, isEmpty);
      });

      test('should save and retrieve multiple HostModels', () async {
        // Arrange
        const host1 = HostModel(
          id: 'host-1',
          serverId: 'server-1',
          name: 'host-1',
          instance: 'instance-1:9100',
          labels: {'env': 'prod'},
        );

        const host2 = HostModel(
          id: 'host-2',
          serverId: 'server-1',
          name: 'host-2',
          instance: 'instance-2:9100',
          labels: {'env': 'dev'},
        );

        // Act
        await testBox.put('host1', host1);
        await testBox.put('host2', host2);
        
        final retrieved1 = testBox.get('host1') as HostModel;
        final retrieved2 = testBox.get('host2') as HostModel;

        // Assert
        expect(retrieved1.id, equals(host1.id));
        expect(retrieved1.name, equals(host1.name));
        expect(retrieved1.labels['env'], equals('prod'));
        expect(retrieved2.id, equals(host2.id));
        expect(retrieved2.name, equals(host2.name));
        expect(retrieved2.labels['env'], equals('dev'));
      });

      test('should preserve complex label structures', () async {
        // Arrange
        const host = HostModel(
          id: 'complex-host',
          serverId: 'server-id',
          name: 'complex-host',
          instance: '10.0.0.1:9100',
          labels: {
            'label1': 'value1',
            'label2': 'value2',
            'label3': 'value3',
            'special-chars': 'value_with-special.chars',
            'unicode': 'значение',
          },
        );

        // Act
        await testBox.put('complex', host);
        final retrieved = testBox.get('complex') as HostModel;

        // Assert
        expect(retrieved.labels.length, equals(5));
        expect(retrieved.labels['special-chars'], equals('value_with-special.chars'));
        expect(retrieved.labels['unicode'], equals('значение'));
      });
    });

    group('Mixed TypeAdapters', () {
      test('should save and retrieve both PrometheusServerModel and HostModel in same box', () async {
        // Arrange
        final server = PrometheusServerModel(
          id: 'server-id',
          url: 'https://prometheus.example.com',
          name: 'Test Server',
          isAvailable: true,
          lastChecked: DateTime(2024, 1, 15),
        );

        const host = HostModel(
          id: 'host-id',
          serverId: 'server-id',
          name: 'test-host',
          instance: 'localhost:9100',
          labels: {'env': 'test'},
        );

        // Act
        await testBox.put('server', server);
        await testBox.put('host', host);
        
        final retrievedServer = testBox.get('server') as PrometheusServerModel;
        final retrievedHost = testBox.get('host') as HostModel;

        // Assert
        expect(retrievedServer, isA<PrometheusServerModel>());
        expect(retrievedServer.id, equals(server.id));
        expect(retrievedHost, isA<HostModel>());
        expect(retrievedHost.id, equals(host.id));
      });
    });
  });
}
