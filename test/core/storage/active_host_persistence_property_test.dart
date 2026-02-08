import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:faker/faker.dart';
import 'package:hive/hive.dart';
import 'package:prometheus_mobile_monitor/core/storage/local_storage_service.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/host_model.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/prometheus_server_model.dart';

void main() {
  group('Property Test: Active Host Persistence', () {
    late LocalStorageService service;
    late Box serversBox;
    late Box hostsBox;
    late Box settingsBox;
    late Box metricsCacheBox;
    final faker = Faker();
    final random = Random();

    setUp(() async {
      // Initialize Hive for testing
      Hive.init('./test/hive_active_host_property_test_data');
      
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

    // Feature: prometheus-mobile-monitor, Property 21: Персистентность активного хоста
    // **Validates: Requirements 9.4**
    test(
      'for any selected active host, '
      'after saving the selection and restarting the application (simulated by creating new service instance), '
      'the same host should be active (round-trip)',
      () async {
        // Run property test 100 times with different active host selections
        for (int i = 0; i < 100; i++) {
          // Generate a random host ID
          final activeHostId = faker.guid.guid();

          // Step 1: Save active host ID
          await service.saveActiveHostId(activeHostId);

          // Step 2: Simulate application restart by creating a new service instance
          // that uses the same boxes (simulating persistence across restarts)
          final newService = LocalStorageService(
            serversBox: serversBox,
            hostsBox: hostsBox,
            settingsBox: settingsBox,
            metricsCacheBox: metricsCacheBox,
          );

          // Step 3: Load active host ID from the new service instance
          final loadedActiveHostId = newService.getActiveHostId();

          // Step 4: Verify round-trip property
          expect(
            loadedActiveHostId,
            isNotNull,
            reason: 'Iteration $i: Active host ID should not be null after persistence',
          );
          expect(
            loadedActiveHostId,
            equals(activeHostId),
            reason: 'Iteration $i: Active host ID should match after round-trip',
          );

          // Clear active host for next iteration
          await service.clearActiveHostId();
        }
      },
    );

    // Additional property: Null active host should persist correctly
    test(
      'when no active host is set, '
      'after application restart, '
      'the active host should remain null',
      () async {
        for (int i = 0; i < 100; i++) {
          // Ensure no active host is set
          await service.clearActiveHostId();

          // Simulate application restart
          final newService = LocalStorageService(
            serversBox: serversBox,
            hostsBox: hostsBox,
            settingsBox: settingsBox,
            metricsCacheBox: metricsCacheBox,
          );

          // Load active host ID
          final loadedActiveHostId = newService.getActiveHostId();

          // Verify it's null
          expect(
            loadedActiveHostId,
            isNull,
            reason: 'Iteration $i: Active host ID should be null when not set',
          );
        }
      },
    );

    // Property: Updating active host should replace previous selection
    test(
      'for any two different host IDs, '
      'after saving the first as active and then the second, '
      'only the second host ID should be active',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate two different host IDs
          final firstHostId = 'first_${faker.guid.guid()}';
          final secondHostId = 'second_${faker.guid.guid()}';

          // Save first host as active
          await service.saveActiveHostId(firstHostId);

          // Verify first host is active
          expect(
            service.getActiveHostId(),
            equals(firstHostId),
            reason: 'Iteration $i: First host should be active',
          );

          // Save second host as active (should replace first)
          await service.saveActiveHostId(secondHostId);

          // Simulate application restart
          final newService = LocalStorageService(
            serversBox: serversBox,
            hostsBox: hostsBox,
            settingsBox: settingsBox,
            metricsCacheBox: metricsCacheBox,
          );

          // Load active host ID
          final loadedActiveHostId = newService.getActiveHostId();

          // Verify only second host is active
          expect(
            loadedActiveHostId,
            equals(secondHostId),
            reason: 'Iteration $i: Only second host should be active after replacement',
          );
          expect(
            loadedActiveHostId,
            isNot(equals(firstHostId)),
            reason: 'Iteration $i: First host should not be active anymore',
          );

          // Clear active host for next iteration
          await service.clearActiveHostId();
        }
      },
    );

    // Property: Clearing active host should remove the selection
    test(
      'for any active host, '
      'after clearing the active host selection, '
      'no active host should be set',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate and save a random host ID
          final activeHostId = faker.guid.guid();
          await service.saveActiveHostId(activeHostId);

          // Verify host is active
          expect(
            service.getActiveHostId(),
            equals(activeHostId),
            reason: 'Iteration $i: Host should be active before clearing',
          );

          // Clear active host
          await service.clearActiveHostId();

          // Simulate application restart
          final newService = LocalStorageService(
            serversBox: serversBox,
            hostsBox: hostsBox,
            settingsBox: settingsBox,
            metricsCacheBox: metricsCacheBox,
          );

          // Load active host ID
          final loadedActiveHostId = newService.getActiveHostId();

          // Verify no active host is set
          expect(
            loadedActiveHostId,
            isNull,
            reason: 'Iteration $i: Active host should be null after clearing',
          );
        }
      },
    );

    // Property: Active host ID with special characters persists correctly
    test(
      'for any host ID containing special characters, '
      'after saving as active and restarting, '
      'the host ID should be preserved exactly',
      () async {
        // Test various special characters in host IDs
        final specialHostIds = [
          'host-with-dashes-${faker.guid.guid()}',
          'host_with_underscores_${faker.guid.guid()}',
          'host.with.dots.${faker.guid.guid()}',
          'host:with:colons:${faker.guid.guid()}',
          'host@with@at@${faker.guid.guid()}',
          'host#with#hash#${faker.guid.guid()}',
          'host\$with\$dollar\$${faker.guid.guid()}',
          'host%with%percent%${faker.guid.guid()}',
          'host&with&ampersand&${faker.guid.guid()}',
          'host+with+plus+${faker.guid.guid()}',
        ];

        for (int i = 0; i < specialHostIds.length; i++) {
          final hostId = specialHostIds[i];

          // Save active host ID
          await service.saveActiveHostId(hostId);

          // Simulate application restart
          final newService = LocalStorageService(
            serversBox: serversBox,
            hostsBox: hostsBox,
            settingsBox: settingsBox,
            metricsCacheBox: metricsCacheBox,
          );

          // Load active host ID
          final loadedActiveHostId = newService.getActiveHostId();

          // Verify exact match
          expect(
            loadedActiveHostId,
            equals(hostId),
            reason: 'Iteration $i: Host ID with special characters should match exactly',
          );

          // Clear active host for next iteration
          await service.clearActiveHostId();
        }
      },
    );

    // Property: Active host ID persists even when host is deleted
    test(
      'for any active host ID, '
      'after deleting the corresponding host from storage, '
      'the active host ID should still persist (orphaned reference)',
      () async {
        for (int i = 0; i < 100; i++) {
          // Create a host
          final host = HostModel(
            id: faker.guid.guid(),
            serverId: faker.guid.guid(),
            name: faker.company.name(),
            instance: '${faker.internet.ipv4Address()}:9090',
            labels: generateRandomLabels(),
          );

          // Save the host
          await service.saveHost(host);

          // Set it as active
          await service.saveActiveHostId(host.id);

          // Verify host is active
          expect(
            service.getActiveHostId(),
            equals(host.id),
            reason: 'Iteration $i: Host should be active',
          );

          // Delete the host
          await service.deleteHost(host.id);

          // Verify host is deleted
          expect(
            service.getHost(host.id),
            isNull,
            reason: 'Iteration $i: Host should be deleted',
          );

          // Simulate application restart
          final newService = LocalStorageService(
            serversBox: serversBox,
            hostsBox: hostsBox,
            settingsBox: settingsBox,
            metricsCacheBox: metricsCacheBox,
          );

          // Load active host ID
          final loadedActiveHostId = newService.getActiveHostId();

          // Verify active host ID still persists (orphaned reference)
          // This is expected behavior - the application should handle orphaned references
          expect(
            loadedActiveHostId,
            equals(host.id),
            reason: 'Iteration $i: Active host ID should persist even after host deletion',
          );

          // Clear active host for next iteration
          await service.clearActiveHostId();
        }
      },
    );

    // Property: Active host selection persists through multiple save/load cycles
    test(
      'for any active host ID, '
      'after multiple save and load cycles, '
      'the active host ID should remain consistent',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate a random host ID
          final activeHostId = faker.guid.guid();

          // Perform multiple save/load cycles
          final cycleCount = random.nextInt(5) + 3; // 3 to 7 cycles
          for (int cycle = 0; cycle < cycleCount; cycle++) {
            // Save active host ID
            await service.saveActiveHostId(activeHostId);

            // Simulate application restart
            final newService = LocalStorageService(
              serversBox: serversBox,
              hostsBox: hostsBox,
              settingsBox: settingsBox,
              metricsCacheBox: metricsCacheBox,
            );

            // Load active host ID
            final loadedActiveHostId = newService.getActiveHostId();

            // Verify consistency
            expect(
              loadedActiveHostId,
              equals(activeHostId),
              reason: 'Iteration $i, Cycle $cycle: Active host ID should remain consistent',
            );
          }

          // Clear active host for next iteration
          await service.clearActiveHostId();
        }
      },
    );

    // Property: Active host ID is independent of hosts list changes
    test(
      'for any active host ID, '
      'after modifying the hosts list (adding, updating, or removing other hosts), '
      'the active host ID should remain unchanged',
      () async {
        for (int i = 0; i < 100; i++) {
          // Set an active host ID
          final activeHostId = faker.guid.guid();
          await service.saveActiveHostId(activeHostId);

          // Generate and save a list of hosts (not including the active host)
          final hostCount = random.nextInt(5) + 1; // 1 to 5 hosts
          final hosts = List.generate(
            hostCount,
            (index) => HostModel(
              id: 'other_host_${faker.guid.guid()}',
              serverId: faker.guid.guid(),
              name: faker.company.name(),
              instance: '${faker.internet.ipv4Address()}:9090',
              labels: generateRandomLabels(),
            ),
          );
          await service.saveHosts(hosts);

          // Verify active host ID is unchanged
          expect(
            service.getActiveHostId(),
            equals(activeHostId),
            reason: 'Iteration $i: Active host ID should be unchanged after saving hosts',
          );

          // Add a new host
          final newHost = HostModel(
            id: 'new_host_${faker.guid.guid()}',
            serverId: faker.guid.guid(),
            name: faker.company.name(),
            instance: '${faker.internet.ipv4Address()}:9090',
            labels: generateRandomLabels(),
          );
          await service.saveHost(newHost);

          // Verify active host ID is still unchanged
          expect(
            service.getActiveHostId(),
            equals(activeHostId),
            reason: 'Iteration $i: Active host ID should be unchanged after adding a host',
          );

          // Delete a host
          if (hosts.isNotEmpty) {
            await service.deleteHost(hosts.first.id);
          }

          // Verify active host ID is still unchanged
          expect(
            service.getActiveHostId(),
            equals(activeHostId),
            reason: 'Iteration $i: Active host ID should be unchanged after deleting a host',
          );

          // Simulate application restart
          final newService = LocalStorageService(
            serversBox: serversBox,
            hostsBox: hostsBox,
            settingsBox: settingsBox,
            metricsCacheBox: metricsCacheBox,
          );

          // Load active host ID
          final loadedActiveHostId = newService.getActiveHostId();

          // Verify active host ID persisted correctly
          expect(
            loadedActiveHostId,
            equals(activeHostId),
            reason: 'Iteration $i: Active host ID should persist correctly after host list changes',
          );

          // Clear for next iteration
          await service.clearActiveHostId();
          await service.saveHosts([]);
        }
      },
    );

    // Property: Active host ID is independent of servers list changes
    test(
      'for any active host ID, '
      'after modifying the servers list (adding, updating, or removing servers), '
      'the active host ID should remain unchanged',
      () async {
        for (int i = 0; i < 100; i++) {
          // Set an active host ID
          final activeHostId = faker.guid.guid();
          await service.saveActiveHostId(activeHostId);

          // Generate and save a list of servers
          final serverCount = random.nextInt(5) + 1; // 1 to 5 servers
          final servers = List.generate(
            serverCount,
            (index) => PrometheusServerModel(
              id: faker.guid.guid(),
              url: faker.internet.httpsUrl(),
              name: faker.company.name(),
              isAvailable: random.nextBool(),
              lastChecked: random.nextBool() ? faker.date.dateTime() : null,
            ),
          );
          await service.saveServers(servers);

          // Verify active host ID is unchanged
          expect(
            service.getActiveHostId(),
            equals(activeHostId),
            reason: 'Iteration $i: Active host ID should be unchanged after saving servers',
          );

          // Simulate application restart
          final newService = LocalStorageService(
            serversBox: serversBox,
            hostsBox: hostsBox,
            settingsBox: settingsBox,
            metricsCacheBox: metricsCacheBox,
          );

          // Load active host ID
          final loadedActiveHostId = newService.getActiveHostId();

          // Verify active host ID persisted correctly
          expect(
            loadedActiveHostId,
            equals(activeHostId),
            reason: 'Iteration $i: Active host ID should persist correctly after server list changes',
          );

          // Clear for next iteration
          await service.clearActiveHostId();
          await service.saveServers([]);
        }
      },
    );

    // Property: clearAll should remove active host ID
    test(
      'for any active host ID, '
      'after calling clearAll (simulating user sign out), '
      'the active host ID should be removed',
      () async {
        for (int i = 0; i < 100; i++) {
          // Set an active host ID
          final activeHostId = faker.guid.guid();
          await service.saveActiveHostId(activeHostId);

          // Verify host is active
          expect(
            service.getActiveHostId(),
            equals(activeHostId),
            reason: 'Iteration $i: Host should be active before clearAll',
          );

          // Call clearAll (simulating sign out)
          await service.clearAll();

          // Simulate application restart
          final newService = LocalStorageService(
            serversBox: serversBox,
            hostsBox: hostsBox,
            settingsBox: settingsBox,
            metricsCacheBox: metricsCacheBox,
          );

          // Load active host ID
          final loadedActiveHostId = newService.getActiveHostId();

          // Verify active host ID is removed
          expect(
            loadedActiveHostId,
            isNull,
            reason: 'Iteration $i: Active host ID should be null after clearAll',
          );
        }
      },
    );
  });
}
