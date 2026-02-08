import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:faker/faker.dart';
import 'package:hive/hive.dart';
import 'package:prometheus_mobile_monitor/core/storage/local_storage_service.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/prometheus_server_model.dart';

void main() {
  group('Property Test: Server Persistence', () {
    late LocalStorageService service;
    late Box serversBox;
    late Box hostsBox;
    late Box settingsBox;
    late Box metricsCacheBox;
    final faker = Faker();
    final random = Random();

    setUp(() async {
      // Initialize Hive for testing
      Hive.init('./test/hive_property_test_data');
      
      // Register adapters if not already registered
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(PrometheusServerModelAdapter());
      }

      // Open test boxes with unique names for property tests
      serversBox = await Hive.openBox('property_test_servers_${random.nextInt(100000)}');
      hostsBox = await Hive.openBox('property_test_hosts_${random.nextInt(100000)}');
      settingsBox = await Hive.openBox('property_test_settings_${random.nextInt(100000)}');
      metricsCacheBox = await Hive.openBox('property_test_metrics_cache_${random.nextInt(100000)}');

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

    // Feature: prometheus-mobile-monitor, Property 4: Персистентность серверов
    // **Validates: Requirements 2.2, 9.1, 9.2**
    test(
      'for any list of Prometheus servers, '
      'after saving to local storage and loading, '
      'the loaded list should contain the same servers with the same properties (round-trip)',
      () async {
        // Run property test 100 times with different server lists
        for (int i = 0; i < 100; i++) {
          // Generate random number of servers (0 to 10)
          final serverCount = random.nextInt(11);
          
          // Generate random server data
          final servers = List.generate(
            serverCount,
            (index) {
              // Generate random availability status
              final isAvailable = random.nextBool();
              
              // Generate random lastChecked (50% chance of being null)
              final lastChecked = random.nextBool()
                  ? faker.date.dateTime(minYear: 2020, maxYear: 2024)
                  : null;
              
              return PrometheusServerModel(
                id: faker.guid.guid(),
                url: faker.internet.httpsUrl(),
                name: faker.company.name(),
                isAvailable: isAvailable,
                lastChecked: lastChecked,
              );
            },
          );

          // Step 1: Save servers to storage
          await service.saveServers(servers);

          // Step 2: Load servers from storage
          final loadedServers = service.getServers();

          // Step 3: Verify round-trip property
          // The number of servers should match
          expect(
            loadedServers.length,
            equals(servers.length),
            reason: 'Iteration $i: Server count should match after round-trip',
          );

          // Verify each server's properties are preserved
          for (int j = 0; j < servers.length; j++) {
            final original = servers[j];
            // Find the corresponding loaded server by ID
            final loaded = loadedServers.firstWhere(
              (s) => s.id == original.id,
              orElse: () => throw Exception('Server with id ${original.id} not found'),
            );

            // Verify all properties match
            expect(
              loaded.id,
              equals(original.id),
              reason: 'Iteration $i, Server $j: ID should match',
            );
            expect(
              loaded.url,
              equals(original.url),
              reason: 'Iteration $i, Server $j: URL should match',
            );
            expect(
              loaded.name,
              equals(original.name),
              reason: 'Iteration $i, Server $j: Name should match',
            );
            expect(
              loaded.isAvailable,
              equals(original.isAvailable),
              reason: 'Iteration $i, Server $j: isAvailable should match',
            );
            
            // Handle DateTime comparison (may have slight differences due to serialization)
            if (original.lastChecked != null) {
              expect(
                loaded.lastChecked,
                isNotNull,
                reason: 'Iteration $i, Server $j: lastChecked should not be null',
              );
              expect(
                loaded.lastChecked!.millisecondsSinceEpoch,
                equals(original.lastChecked!.millisecondsSinceEpoch),
                reason: 'Iteration $i, Server $j: lastChecked timestamp should match',
              );
            } else {
              expect(
                loaded.lastChecked,
                isNull,
                reason: 'Iteration $i, Server $j: lastChecked should be null',
              );
            }
          }

          // Clear storage for next iteration
          await service.saveServers([]);
        }
      },
    );

    // Additional property: Empty list should persist correctly
    test(
      'for an empty list of servers, '
      'after saving and loading, '
      'the loaded list should also be empty',
      () async {
        for (int i = 0; i < 100; i++) {
          // Save empty list
          await service.saveServers([]);

          // Load servers
          final loadedServers = service.getServers();

          // Verify empty list
          expect(
            loadedServers,
            isEmpty,
            reason: 'Iteration $i: Empty list should persist correctly',
          );
        }
      },
    );

    // Property: Saving new servers should replace old servers
    test(
      'for any two different lists of servers, '
      'after saving the first list and then the second list, '
      'only the second list should be present in storage',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate first list of servers
          final firstServerCount = random.nextInt(5) + 1; // 1 to 5 servers
          final firstServers = List.generate(
            firstServerCount,
            (index) => PrometheusServerModel(
              id: 'first_${faker.guid.guid()}',
              url: faker.internet.httpsUrl(),
              name: 'First ${faker.company.name()}',
              isAvailable: random.nextBool(),
              lastChecked: random.nextBool() ? faker.date.dateTime() : null,
            ),
          );

          // Generate second list of servers (different IDs)
          final secondServerCount = random.nextInt(5) + 1; // 1 to 5 servers
          final secondServers = List.generate(
            secondServerCount,
            (index) => PrometheusServerModel(
              id: 'second_${faker.guid.guid()}',
              url: faker.internet.httpsUrl(),
              name: 'Second ${faker.company.name()}',
              isAvailable: random.nextBool(),
              lastChecked: random.nextBool() ? faker.date.dateTime() : null,
            ),
          );

          // Save first list
          await service.saveServers(firstServers);

          // Save second list (should replace first)
          await service.saveServers(secondServers);

          // Load servers
          final loadedServers = service.getServers();

          // Verify only second list is present
          expect(
            loadedServers.length,
            equals(secondServers.length),
            reason: 'Iteration $i: Only second list should be present',
          );

          // Verify no servers from first list are present
          for (final firstServer in firstServers) {
            final found = loadedServers.any((s) => s.id == firstServer.id);
            expect(
              found,
              isFalse,
              reason: 'Iteration $i: Server from first list should not be present',
            );
          }

          // Verify all servers from second list are present
          for (final secondServer in secondServers) {
            final found = loadedServers.any((s) => s.id == secondServer.id);
            expect(
              found,
              isTrue,
              reason: 'Iteration $i: Server from second list should be present',
            );
          }

          // Clear storage for next iteration
          await service.saveServers([]);
        }
      },
    );

    // Property: Individual server save should preserve existing servers
    test(
      'for any existing list of servers, '
      'after saving a new individual server, '
      'all original servers plus the new server should be present',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate initial list of servers
          final initialServerCount = random.nextInt(5) + 1; // 1 to 5 servers
          final initialServers = List.generate(
            initialServerCount,
            (index) => PrometheusServerModel(
              id: 'initial_${faker.guid.guid()}',
              url: faker.internet.httpsUrl(),
              name: faker.company.name(),
              isAvailable: random.nextBool(),
              lastChecked: random.nextBool() ? faker.date.dateTime() : null,
            ),
          );

          // Save initial servers
          await service.saveServers(initialServers);

          // Create a new server
          final newServer = PrometheusServerModel(
            id: 'new_${faker.guid.guid()}',
            url: faker.internet.httpsUrl(),
            name: 'New ${faker.company.name()}',
            isAvailable: random.nextBool(),
            lastChecked: random.nextBool() ? faker.date.dateTime() : null,
          );

          // Save new server individually
          await service.saveServer(newServer);

          // Load all servers
          final loadedServers = service.getServers();

          // Verify count is correct (initial + 1)
          expect(
            loadedServers.length,
            equals(initialServers.length + 1),
            reason: 'Iteration $i: Should have initial servers plus new server',
          );

          // Verify all initial servers are still present
          for (final initialServer in initialServers) {
            final found = loadedServers.any((s) => s.id == initialServer.id);
            expect(
              found,
              isTrue,
              reason: 'Iteration $i: Initial server should still be present',
            );
          }

          // Verify new server is present
          final newServerFound = loadedServers.any((s) => s.id == newServer.id);
          expect(
            newServerFound,
            isTrue,
            reason: 'Iteration $i: New server should be present',
          );

          // Clear storage for next iteration
          await service.saveServers([]);
        }
      },
    );

    // Property: Server update should preserve ID and update other properties
    test(
      'for any existing server, '
      'after updating its properties and saving, '
      'the server ID should remain the same but other properties should be updated',
      () async {
        for (int i = 0; i < 100; i++) {
          // Create initial server
          final serverId = faker.guid.guid();
          final initialServer = PrometheusServerModel(
            id: serverId,
            url: faker.internet.httpsUrl(),
            name: faker.company.name(),
            isAvailable: random.nextBool(),
            lastChecked: random.nextBool() ? faker.date.dateTime() : null,
          );

          // Save initial server
          await service.saveServer(initialServer);

          // Create updated server with same ID but different properties
          final updatedServer = PrometheusServerModel(
            id: serverId, // Same ID
            url: faker.internet.httpsUrl(), // Different URL
            name: 'Updated ${faker.company.name()}', // Different name
            isAvailable: !initialServer.isAvailable, // Opposite availability
            lastChecked: faker.date.dateTime(), // Different timestamp
          );

          // Save updated server
          await service.saveServer(updatedServer);

          // Load the server
          final loadedServer = service.getServer(serverId);

          // Verify server exists
          expect(
            loadedServer,
            isNotNull,
            reason: 'Iteration $i: Server should exist',
          );

          // Verify ID is preserved
          expect(
            loadedServer!.id,
            equals(serverId),
            reason: 'Iteration $i: Server ID should be preserved',
          );

          // Verify properties are updated
          expect(
            loadedServer.url,
            equals(updatedServer.url),
            reason: 'Iteration $i: URL should be updated',
          );
          expect(
            loadedServer.name,
            equals(updatedServer.name),
            reason: 'Iteration $i: Name should be updated',
          );
          expect(
            loadedServer.isAvailable,
            equals(updatedServer.isAvailable),
            reason: 'Iteration $i: isAvailable should be updated',
          );

          // Clear storage for next iteration
          await service.saveServers([]);
        }
      },
    );

    // Property: Deleting a server should remove only that server
    test(
      'for any list of servers, '
      'after deleting one server, '
      'only that server should be removed and others should remain',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate list of servers (at least 2)
          final serverCount = random.nextInt(5) + 2; // 2 to 6 servers
          final servers = List.generate(
            serverCount,
            (index) => PrometheusServerModel(
              id: 'server_${index}_${faker.guid.guid()}',
              url: faker.internet.httpsUrl(),
              name: faker.company.name(),
              isAvailable: random.nextBool(),
              lastChecked: random.nextBool() ? faker.date.dateTime() : null,
            ),
          );

          // Save servers
          await service.saveServers(servers);

          // Pick a random server to delete
          final serverToDelete = servers[random.nextInt(servers.length)];

          // Delete the server
          await service.deleteServer(serverToDelete.id);

          // Load remaining servers
          final loadedServers = service.getServers();

          // Verify count is correct (original - 1)
          expect(
            loadedServers.length,
            equals(servers.length - 1),
            reason: 'Iteration $i: Should have one less server',
          );

          // Verify deleted server is not present
          final deletedServerFound = loadedServers.any((s) => s.id == serverToDelete.id);
          expect(
            deletedServerFound,
            isFalse,
            reason: 'Iteration $i: Deleted server should not be present',
          );

          // Verify all other servers are still present
          for (final server in servers) {
            if (server.id != serverToDelete.id) {
              final found = loadedServers.any((s) => s.id == server.id);
              expect(
                found,
                isTrue,
                reason: 'Iteration $i: Other servers should still be present',
              );
            }
          }

          // Clear storage for next iteration
          await service.saveServers([]);
        }
      },
    );
  });
}
