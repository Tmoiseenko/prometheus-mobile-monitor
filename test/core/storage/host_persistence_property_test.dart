import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:faker/faker.dart';
import 'package:hive/hive.dart';
import 'package:prometheus_mobile_monitor/core/storage/local_storage_service.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/host_model.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/prometheus_server_model.dart';

void main() {
  group('Property Test: Host Persistence', () {
    late LocalStorageService service;
    late Box serversBox;
    late Box hostsBox;
    late Box settingsBox;
    late Box metricsCacheBox;
    final faker = Faker();
    final random = Random();

    setUp(() async {
      // Initialize Hive for testing
      Hive.init('./test/hive_host_property_test_data');
      
      // Register adapters if not already registered
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(PrometheusServerModelAdapter());
      }
      if (!Hive.isAdapterRegistered(1)) {
        Hive.registerAdapter(HostModelAdapter());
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

    /// Helper function to generate random labels
    Map<String, String> generateRandomLabels() {
      final labelCount = random.nextInt(5); // 0 to 4 labels
      final labels = <String, String>{};
      for (int i = 0; i < labelCount; i++) {
        labels['label_${faker.lorem.word()}'] = faker.lorem.word();
      }
      return labels;
    }

    // Feature: prometheus-mobile-monitor, Property 7: Персистентность хостов
    // **Validates: Requirements 3.2, 9.3**
    test(
      'for any list of hosts with server relationships, '
      'after saving to local storage and loading, '
      'the loaded list should contain the same hosts with the same properties and server relationships (round-trip)',
      () async {
        // Run property test 100 times with different host lists
        for (int i = 0; i < 100; i++) {
          // Generate random number of hosts (0 to 10)
          final hostCount = random.nextInt(11);
          
          // Generate random host data
          final hosts = List.generate(
            hostCount,
            (index) {
              return HostModel(
                id: faker.guid.guid(),
                serverId: faker.guid.guid(), // Random server ID
                name: faker.company.name(),
                instance: '${faker.internet.ipv4Address()}:${faker.randomGenerator.integer(65535, min: 1024)}',
                labels: generateRandomLabels(),
              );
            },
          );

          // Step 1: Save hosts to storage
          await service.saveHosts(hosts);

          // Step 2: Load hosts from storage
          final loadedHosts = service.getHosts();

          // Step 3: Verify round-trip property
          // The number of hosts should match
          expect(
            loadedHosts.length,
            equals(hosts.length),
            reason: 'Iteration $i: Host count should match after round-trip',
          );

          // Verify each host's properties are preserved
          for (int j = 0; j < hosts.length; j++) {
            final original = hosts[j];
            // Find the corresponding loaded host by ID
            final loaded = loadedHosts.firstWhere(
              (h) => h.id == original.id,
              orElse: () => throw Exception('Host with id ${original.id} not found'),
            );

            // Verify all properties match
            expect(
              loaded.id,
              equals(original.id),
              reason: 'Iteration $i, Host $j: ID should match',
            );
            expect(
              loaded.serverId,
              equals(original.serverId),
              reason: 'Iteration $i, Host $j: serverId should match (server relationship preserved)',
            );
            expect(
              loaded.name,
              equals(original.name),
              reason: 'Iteration $i, Host $j: Name should match',
            );
            expect(
              loaded.instance,
              equals(original.instance),
              reason: 'Iteration $i, Host $j: Instance should match',
            );
            
            // Verify labels map
            expect(
              loaded.labels.length,
              equals(original.labels.length),
              reason: 'Iteration $i, Host $j: Labels count should match',
            );
            
            for (final key in original.labels.keys) {
              expect(
                loaded.labels.containsKey(key),
                isTrue,
                reason: 'Iteration $i, Host $j: Label key "$key" should exist',
              );
              expect(
                loaded.labels[key],
                equals(original.labels[key]),
                reason: 'Iteration $i, Host $j: Label value for "$key" should match',
              );
            }
          }

          // Clear storage for next iteration
          await service.saveHosts([]);
        }
      },
    );

    // Additional property: Empty list should persist correctly
    test(
      'for an empty list of hosts, '
      'after saving and loading, '
      'the loaded list should also be empty',
      () async {
        for (int i = 0; i < 100; i++) {
          // Save empty list
          await service.saveHosts([]);

          // Load hosts
          final loadedHosts = service.getHosts();

          // Verify empty list
          expect(
            loadedHosts,
            isEmpty,
            reason: 'Iteration $i: Empty list should persist correctly',
          );
        }
      },
    );

    // Property: Saving new hosts should replace old hosts
    test(
      'for any two different lists of hosts, '
      'after saving the first list and then the second list, '
      'only the second list should be present in storage',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate first list of hosts
          final firstHostCount = random.nextInt(5) + 1; // 1 to 5 hosts
          final firstHosts = List.generate(
            firstHostCount,
            (index) => HostModel(
              id: 'first_${faker.guid.guid()}',
              serverId: faker.guid.guid(),
              name: 'First ${faker.company.name()}',
              instance: '${faker.internet.ipv4Address()}:9090',
              labels: generateRandomLabels(),
            ),
          );

          // Generate second list of hosts (different IDs)
          final secondHostCount = random.nextInt(5) + 1; // 1 to 5 hosts
          final secondHosts = List.generate(
            secondHostCount,
            (index) => HostModel(
              id: 'second_${faker.guid.guid()}',
              serverId: faker.guid.guid(),
              name: 'Second ${faker.company.name()}',
              instance: '${faker.internet.ipv4Address()}:9090',
              labels: generateRandomLabels(),
            ),
          );

          // Save first list
          await service.saveHosts(firstHosts);

          // Save second list (should replace first)
          await service.saveHosts(secondHosts);

          // Load hosts
          final loadedHosts = service.getHosts();

          // Verify only second list is present
          expect(
            loadedHosts.length,
            equals(secondHosts.length),
            reason: 'Iteration $i: Only second list should be present',
          );

          // Verify no hosts from first list are present
          for (final firstHost in firstHosts) {
            final found = loadedHosts.any((h) => h.id == firstHost.id);
            expect(
              found,
              isFalse,
              reason: 'Iteration $i: Host from first list should not be present',
            );
          }

          // Verify all hosts from second list are present
          for (final secondHost in secondHosts) {
            final found = loadedHosts.any((h) => h.id == secondHost.id);
            expect(
              found,
              isTrue,
              reason: 'Iteration $i: Host from second list should be present',
            );
          }

          // Clear storage for next iteration
          await service.saveHosts([]);
        }
      },
    );

    // Property: Individual host save should preserve existing hosts
    test(
      'for any existing list of hosts, '
      'after saving a new individual host, '
      'all original hosts plus the new host should be present',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate initial list of hosts
          final initialHostCount = random.nextInt(5) + 1; // 1 to 5 hosts
          final initialHosts = List.generate(
            initialHostCount,
            (index) => HostModel(
              id: 'initial_${faker.guid.guid()}',
              serverId: faker.guid.guid(),
              name: faker.company.name(),
              instance: '${faker.internet.ipv4Address()}:9090',
              labels: generateRandomLabels(),
            ),
          );

          // Save initial hosts
          await service.saveHosts(initialHosts);

          // Create a new host
          final newHost = HostModel(
            id: 'new_${faker.guid.guid()}',
            serverId: faker.guid.guid(),
            name: 'New ${faker.company.name()}',
            instance: '${faker.internet.ipv4Address()}:9090',
            labels: generateRandomLabels(),
          );

          // Save new host individually
          await service.saveHost(newHost);

          // Load all hosts
          final loadedHosts = service.getHosts();

          // Verify count is correct (initial + 1)
          expect(
            loadedHosts.length,
            equals(initialHosts.length + 1),
            reason: 'Iteration $i: Should have initial hosts plus new host',
          );

          // Verify all initial hosts are still present
          for (final initialHost in initialHosts) {
            final found = loadedHosts.any((h) => h.id == initialHost.id);
            expect(
              found,
              isTrue,
              reason: 'Iteration $i: Initial host should still be present',
            );
          }

          // Verify new host is present
          final newHostFound = loadedHosts.any((h) => h.id == newHost.id);
          expect(
            newHostFound,
            isTrue,
            reason: 'Iteration $i: New host should be present',
          );

          // Clear storage for next iteration
          await service.saveHosts([]);
        }
      },
    );

    // Property: Host update should preserve ID and serverId but update other properties
    test(
      'for any existing host, '
      'after updating its properties and saving, '
      'the host ID and serverId should remain the same but other properties should be updated',
      () async {
        for (int i = 0; i < 100; i++) {
          // Create initial host
          final hostId = faker.guid.guid();
          final serverId = faker.guid.guid();
          final initialHost = HostModel(
            id: hostId,
            serverId: serverId,
            name: faker.company.name(),
            instance: '${faker.internet.ipv4Address()}:9090',
            labels: generateRandomLabels(),
          );

          // Save initial host
          await service.saveHost(initialHost);

          // Create updated host with same ID and serverId but different properties
          final updatedHost = HostModel(
            id: hostId, // Same ID
            serverId: serverId, // Same serverId (server relationship preserved)
            name: 'Updated ${faker.company.name()}', // Different name
            instance: '${faker.internet.ipv4Address()}:9091', // Different instance
            labels: generateRandomLabels(), // Different labels
          );

          // Save updated host
          await service.saveHost(updatedHost);

          // Load the host
          final loadedHost = service.getHost(hostId);

          // Verify host exists
          expect(
            loadedHost,
            isNotNull,
            reason: 'Iteration $i: Host should exist',
          );

          // Verify ID is preserved
          expect(
            loadedHost!.id,
            equals(hostId),
            reason: 'Iteration $i: Host ID should be preserved',
          );

          // Verify serverId is preserved (server relationship)
          expect(
            loadedHost.serverId,
            equals(serverId),
            reason: 'Iteration $i: Server ID should be preserved (server relationship)',
          );

          // Verify properties are updated
          expect(
            loadedHost.name,
            equals(updatedHost.name),
            reason: 'Iteration $i: Name should be updated',
          );
          expect(
            loadedHost.instance,
            equals(updatedHost.instance),
            reason: 'Iteration $i: Instance should be updated',
          );

          // Clear storage for next iteration
          await service.saveHosts([]);
        }
      },
    );

    // Property: Deleting a host should remove only that host
    test(
      'for any list of hosts, '
      'after deleting one host, '
      'only that host should be removed and others should remain',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate list of hosts (at least 2)
          final hostCount = random.nextInt(5) + 2; // 2 to 6 hosts
          final hosts = List.generate(
            hostCount,
            (index) => HostModel(
              id: 'host_${index}_${faker.guid.guid()}',
              serverId: faker.guid.guid(),
              name: faker.company.name(),
              instance: '${faker.internet.ipv4Address()}:9090',
              labels: generateRandomLabels(),
            ),
          );

          // Save hosts
          await service.saveHosts(hosts);

          // Pick a random host to delete
          final hostToDelete = hosts[random.nextInt(hosts.length)];

          // Delete the host
          await service.deleteHost(hostToDelete.id);

          // Load remaining hosts
          final loadedHosts = service.getHosts();

          // Verify count is correct (original - 1)
          expect(
            loadedHosts.length,
            equals(hosts.length - 1),
            reason: 'Iteration $i: Should have one less host',
          );

          // Verify deleted host is not present
          final deletedHostFound = loadedHosts.any((h) => h.id == hostToDelete.id);
          expect(
            deletedHostFound,
            isFalse,
            reason: 'Iteration $i: Deleted host should not be present',
          );

          // Verify all other hosts are still present
          for (final host in hosts) {
            if (host.id != hostToDelete.id) {
              final found = loadedHosts.any((h) => h.id == host.id);
              expect(
                found,
                isTrue,
                reason: 'Iteration $i: Other hosts should still be present',
              );
            }
          }

          // Clear storage for next iteration
          await service.saveHosts([]);
        }
      },
    );

    // Property: Server relationship filtering works correctly
    test(
      'for any list of hosts with different server IDs, '
      'getHostsForServer should return only hosts for the specified server',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate 2-3 different server IDs
          final serverCount = random.nextInt(2) + 2; // 2 to 3 servers
          final serverIds = List.generate(
            serverCount,
            (index) => 'server_${faker.guid.guid()}',
          );

          // Generate hosts for each server
          final allHosts = <HostModel>[];
          final hostsByServer = <String, List<HostModel>>{};

          for (final serverId in serverIds) {
            final hostsForServer = List.generate(
              random.nextInt(5) + 1, // 1 to 5 hosts per server
              (index) => HostModel(
                id: 'host_${serverId}_${index}_${faker.guid.guid()}',
                serverId: serverId,
                name: faker.company.name(),
                instance: '${faker.internet.ipv4Address()}:9090',
                labels: generateRandomLabels(),
              ),
            );
            allHosts.addAll(hostsForServer);
            hostsByServer[serverId] = hostsForServer;
          }

          // Save all hosts
          await service.saveHosts(allHosts);

          // Verify filtering for each server
          for (final serverId in serverIds) {
            final filteredHosts = service.getHostsForServer(serverId);
            final expectedHosts = hostsByServer[serverId]!;

            // Verify count matches
            expect(
              filteredHosts.length,
              equals(expectedHosts.length),
              reason: 'Iteration $i, Server $serverId: Host count should match',
            );

            // Verify all returned hosts belong to the correct server
            for (final host in filteredHosts) {
              expect(
                host.serverId,
                equals(serverId),
                reason: 'Iteration $i, Server $serverId: All hosts should belong to this server',
              );
            }

            // Verify all expected hosts are present
            for (final expectedHost in expectedHosts) {
              final found = filteredHosts.any((h) => h.id == expectedHost.id);
              expect(
                found,
                isTrue,
                reason: 'Iteration $i, Server $serverId: Expected host should be present',
              );
            }
          }

          // Clear storage for next iteration
          await service.saveHosts([]);
        }
      },
    );

    // Property: Labels with special characters persist correctly
    test(
      'for any host with labels containing special characters, '
      'after saving and loading, '
      'all labels including special characters should be preserved',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate labels with special characters
          final specialLabels = <String, String>{
            'label_with_spaces': 'value with spaces',
            'label-with-dashes': 'value-with-dashes',
            'label_with_numbers_123': 'value_456',
            'label.with.dots': 'value.with.dots',
            'label_with_unicode': 'значение_на_русском',
            'label_with_symbols': 'value!@#\$%',
          };

          final host = HostModel(
            id: faker.guid.guid(),
            serverId: faker.guid.guid(),
            name: faker.company.name(),
            instance: '${faker.internet.ipv4Address()}:9090',
            labels: specialLabels,
          );

          // Save host
          await service.saveHost(host);

          // Load host
          final loadedHost = service.getHost(host.id);

          // Verify host exists
          expect(
            loadedHost,
            isNotNull,
            reason: 'Iteration $i: Host should exist',
          );

          // Verify all labels are preserved
          expect(
            loadedHost!.labels.length,
            equals(specialLabels.length),
            reason: 'Iteration $i: Label count should match',
          );

          for (final key in specialLabels.keys) {
            expect(
              loadedHost.labels.containsKey(key),
              isTrue,
              reason: 'Iteration $i: Label key "$key" should exist',
            );
            expect(
              loadedHost.labels[key],
              equals(specialLabels[key]),
              reason: 'Iteration $i: Label value for "$key" should match exactly',
            );
          }

          // Clear storage for next iteration
          await service.saveHosts([]);
        }
      },
    );

    // Property: Empty labels map persists correctly
    test(
      'for any host with empty labels map, '
      'after saving and loading, '
      'the labels map should remain empty',
      () async {
        for (int i = 0; i < 100; i++) {
          final host = HostModel(
            id: faker.guid.guid(),
            serverId: faker.guid.guid(),
            name: faker.company.name(),
            instance: '${faker.internet.ipv4Address()}:9090',
            labels: {}, // Empty labels
          );

          // Save host
          await service.saveHost(host);

          // Load host
          final loadedHost = service.getHost(host.id);

          // Verify host exists
          expect(
            loadedHost,
            isNotNull,
            reason: 'Iteration $i: Host should exist',
          );

          // Verify labels map is empty
          expect(
            loadedHost!.labels,
            isEmpty,
            reason: 'Iteration $i: Labels map should be empty',
          );

          // Clear storage for next iteration
          await service.saveHosts([]);
        }
      },
    );
  });
}
