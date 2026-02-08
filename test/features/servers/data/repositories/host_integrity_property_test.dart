import 'dart:math';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:faker/faker.dart';
import 'package:hive/hive.dart';
import 'package:prometheus_mobile_monitor/core/storage/local_storage_service.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/datasources/prometheus_api_client.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/host_model.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/prometheus_server_model.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/repositories/host_repository.dart';

void main() {
  group('Property Test: Host-Server Relationship Integrity', () {
    late LocalStorageService storageService;
    late PrometheusApiClient apiClient;
    late HostRepository repository;
    late Box serversBox;
    late Box hostsBox;
    late Box settingsBox;
    late Box metricsCacheBox;
    final faker = Faker();
    final random = Random();

    setUp(() async {
      // Initialize Hive for testing
      Hive.init('./test/hive_host_integrity_test_data');

      // Register adapters if not already registered
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(PrometheusServerModelAdapter());
      }
      if (!Hive.isAdapterRegistered(1)) {
        Hive.registerAdapter(HostModelAdapter());
      }

      // Open test boxes with unique names
      serversBox = await Hive.openBox('integrity_test_servers_${random.nextInt(100000)}');
      hostsBox = await Hive.openBox('integrity_test_hosts_${random.nextInt(100000)}');
      settingsBox = await Hive.openBox('integrity_test_settings_${random.nextInt(100000)}');
      metricsCacheBox = await Hive.openBox('integrity_test_metrics_cache_${random.nextInt(100000)}');

      // Create services
      storageService = LocalStorageService(
        serversBox: serversBox,
        hostsBox: hostsBox,
        settingsBox: settingsBox,
        metricsCacheBox: metricsCacheBox,
      );

      apiClient = PrometheusApiClient();

      repository = HostRepository(
        storageService: storageService,
        apiClient: apiClient,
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

    // Feature: prometheus-mobile-monitor, Property 8: Целостность связей сервер-хост
    // **Validates: Requirements 3.6**
    test(
      'for any host in the system, '
      'there must exist a corresponding server to which the host is linked (integrity invariant)',
      () async {
        // Run property test 100 times
        for (int i = 0; i < 100; i++) {
          // Generate random servers (1 to 5)
          final serverCount = random.nextInt(5) + 1;
          final servers = List.generate(
            serverCount,
            (index) => PrometheusServerModel(
              id: 'server_${faker.guid.guid()}',
              url: faker.internet.httpsUrl(),
              name: faker.company.name(),
              isAvailable: faker.randomGenerator.boolean(),
              lastChecked: DateTime.now(),
            ),
          );

          // Save servers to storage
          await storageService.saveServers(servers);

          // Generate hosts linked to existing servers
          final hostCount = random.nextInt(10) + 1; // 1 to 10 hosts
          final hosts = <HostModel>[];

          for (int j = 0; j < hostCount; j++) {
            // Pick a random server from the existing servers
            final server = servers[random.nextInt(servers.length)];

            final host = HostModel(
              id: 'host_${faker.guid.guid()}',
              serverId: server.id, // Link to existing server
              name: faker.company.name(),
              instance: '${faker.internet.ipv4Address()}:${faker.randomGenerator.integer(65535, min: 1024)}',
              labels: {
                'instance': '${faker.internet.ipv4Address()}:9100',
                'job': faker.lorem.word(),
              },
            );

            hosts.add(host);
          }

          // Save hosts to storage
          await storageService.saveHosts(hosts);

          // Verify integrity: For each host, verify its server exists
          for (final host in hosts) {
            final result = await repository.getHostsForServer(host.serverId);

            // Should succeed
            expect(
              result.isRight(),
              isTrue,
              reason: 'Iteration $i: Should be able to get hosts for server ${host.serverId}',
            );

            // Verify the server exists in storage
            final server = storageService.getServer(host.serverId);
            expect(
              server,
              isNotNull,
              reason: 'Iteration $i: Server ${host.serverId} must exist for host ${host.id}',
            );

            // Verify the host is in the list of hosts for that server
            result.fold(
              (failure) => fail('Should not return failure'),
              (hostsForServer) {
                final hostFound = hostsForServer.any((h) => h.id == host.id);
                expect(
                  hostFound,
                  isTrue,
                  reason: 'Iteration $i: Host ${host.id} should be in the list for server ${host.serverId}',
                );
              },
            );
          }

          // Clear storage for next iteration
          await storageService.saveServers([]);
          await storageService.saveHosts([]);
        }
      },
    );

    // Additional property: Orphaned hosts (hosts without valid server) should be detectable
    test(
      'for any host with a non-existent serverId, '
      'the system should be able to detect this integrity violation',
      () async {
        for (int i = 0; i < 100; i++) {
          // Create a server
          final server = PrometheusServerModel(
            id: 'server_${faker.guid.guid()}',
            url: faker.internet.httpsUrl(),
            name: faker.company.name(),
            isAvailable: true,
            lastChecked: DateTime.now(),
          );

          await storageService.saveServer(server);

          // Create a host with a non-existent serverId
          final orphanedHost = HostModel(
            id: 'host_${faker.guid.guid()}',
            serverId: 'non_existent_server_id', // Invalid server reference
            name: faker.company.name(),
            instance: '${faker.internet.ipv4Address()}:9100',
            labels: {'instance': 'localhost:9100', 'job': 'test'},
          );

          await storageService.saveHost(orphanedHost);

          // Try to verify the server exists
          final orphanedServer = storageService.getServer(orphanedHost.serverId);

          // The server should not exist (integrity violation detected)
          expect(
            orphanedServer,
            isNull,
            reason: 'Iteration $i: Orphaned host should have no corresponding server',
          );

          // Clear storage for next iteration
          await storageService.saveServers([]);
          await storageService.saveHosts([]);
        }
      },
    );

    // Property: Deleting a server should not automatically delete its hosts (but creates orphans)
    test(
      'for any server with hosts, '
      'after deleting the server, '
      'the hosts should still exist in storage (as orphans)',
      () async {
        for (int i = 0; i < 100; i++) {
          // Create a server
          final server = PrometheusServerModel(
            id: 'server_${faker.guid.guid()}',
            url: faker.internet.httpsUrl(),
            name: faker.company.name(),
            isAvailable: true,
            lastChecked: DateTime.now(),
          );

          await storageService.saveServer(server);

          // Create hosts for this server
          final hostCount = random.nextInt(5) + 1; // 1 to 5 hosts
          final hosts = List.generate(
            hostCount,
            (index) => HostModel(
              id: 'host_${faker.guid.guid()}',
              serverId: server.id,
              name: faker.company.name(),
              instance: '${faker.internet.ipv4Address()}:9100',
              labels: {'instance': 'localhost:9100', 'job': 'test'},
            ),
          );

          await storageService.saveHosts(hosts);

          // Delete the server
          await storageService.deleteServer(server.id);

          // Verify server is deleted
          final deletedServer = storageService.getServer(server.id);
          expect(
            deletedServer,
            isNull,
            reason: 'Iteration $i: Server should be deleted',
          );

          // Verify hosts still exist (as orphans)
          final allHosts = storageService.getHosts();
          for (final host in hosts) {
            final hostFound = allHosts.any((h) => h.id == host.id);
            expect(
              hostFound,
              isTrue,
              reason: 'Iteration $i: Host ${host.id} should still exist after server deletion',
            );

            // Verify the host is now orphaned (server doesn't exist)
            final hostServer = storageService.getServer(host.serverId);
            expect(
              hostServer,
              isNull,
              reason: 'Iteration $i: Host ${host.id} is now orphaned (server deleted)',
            );
          }

          // Clear storage for next iteration
          await storageService.saveServers([]);
          await storageService.saveHosts([]);
        }
      },
    );

    // Property: Multiple hosts can belong to the same server
    test(
      'for any server, '
      'multiple hosts can be linked to it, '
      'and all should be retrievable via getHostsForServer',
      () async {
        for (int i = 0; i < 100; i++) {
          // Create a server
          final server = PrometheusServerModel(
            id: 'server_${faker.guid.guid()}',
            url: faker.internet.httpsUrl(),
            name: faker.company.name(),
            isAvailable: true,
            lastChecked: DateTime.now(),
          );

          await storageService.saveServer(server);

          // Create multiple hosts for this server (2 to 10)
          final hostCount = random.nextInt(9) + 2;
          final hosts = List.generate(
            hostCount,
            (index) => HostModel(
              id: 'host_${index}_${faker.guid.guid()}',
              serverId: server.id, // All linked to same server
              name: '${faker.company.name()}_$index',
              instance: '${faker.internet.ipv4Address()}:${9100 + index}',
              labels: {
                'instance': '${faker.internet.ipv4Address()}:${9100 + index}',
                'job': 'job_$index',
              },
            ),
          );

          await storageService.saveHosts(hosts);

          // Get hosts for this server
          final result = await repository.getHostsForServer(server.id);

          expect(
            result.isRight(),
            isTrue,
            reason: 'Iteration $i: Should successfully get hosts for server',
          );

          result.fold(
            (failure) => fail('Should not return failure'),
            (retrievedHosts) {
              // Verify all hosts are retrieved
              expect(
                retrievedHosts.length,
                equals(hostCount),
                reason: 'Iteration $i: Should retrieve all hosts for server',
              );

              // Verify each host belongs to the correct server
              for (final host in retrievedHosts) {
                expect(
                  host.serverId,
                  equals(server.id),
                  reason: 'Iteration $i: All hosts should belong to server ${server.id}',
                );
              }

              // Verify all original hosts are present
              for (final originalHost in hosts) {
                final found = retrievedHosts.any((h) => h.id == originalHost.id);
                expect(
                  found,
                  isTrue,
                  reason: 'Iteration $i: Host ${originalHost.id} should be retrieved',
                );
              }
            },
          );

          // Clear storage for next iteration
          await storageService.saveServers([]);
          await storageService.saveHosts([]);
        }
      },
    );

    // Property: Hosts from different servers should not interfere with each other
    test(
      'for any two different servers with their own hosts, '
      'getHostsForServer should return only the hosts for the specified server',
      () async {
        for (int i = 0; i < 100; i++) {
          // Create two servers
          final server1 = PrometheusServerModel(
            id: 'server1_${faker.guid.guid()}',
            url: faker.internet.httpsUrl(),
            name: 'Server 1',
            isAvailable: true,
            lastChecked: DateTime.now(),
          );

          final server2 = PrometheusServerModel(
            id: 'server2_${faker.guid.guid()}',
            url: faker.internet.httpsUrl(),
            name: 'Server 2',
            isAvailable: true,
            lastChecked: DateTime.now(),
          );

          await storageService.saveServers([server1, server2]);

          // Create hosts for server1
          final hosts1Count = random.nextInt(5) + 1;
          final hosts1 = List.generate(
            hosts1Count,
            (index) => HostModel(
              id: 'host1_${faker.guid.guid()}',
              serverId: server1.id,
              name: 'Host for Server 1',
              instance: '${faker.internet.ipv4Address()}:9100',
              labels: {'server': 'server1'},
            ),
          );

          // Create hosts for server2
          final hosts2Count = random.nextInt(5) + 1;
          final hosts2 = List.generate(
            hosts2Count,
            (index) => HostModel(
              id: 'host2_${faker.guid.guid()}',
              serverId: server2.id,
              name: 'Host for Server 2',
              instance: '${faker.internet.ipv4Address()}:9100',
              labels: {'server': 'server2'},
            ),
          );

          await storageService.saveHosts([...hosts1, ...hosts2]);

          // Get hosts for server1
          final result1 = await repository.getHostsForServer(server1.id);
          expect(result1.isRight(), isTrue);

          result1.fold(
            (failure) => fail('Should not return failure'),
            (retrievedHosts1) {
              // Should only get hosts for server1
              expect(
                retrievedHosts1.length,
                equals(hosts1Count),
                reason: 'Iteration $i: Should only get hosts for server1',
              );

              // All hosts should belong to server1
              for (final host in retrievedHosts1) {
                expect(
                  host.serverId,
                  equals(server1.id),
                  reason: 'Iteration $i: All hosts should belong to server1',
                );
              }

              // No hosts from server2 should be present
              for (final host2 in hosts2) {
                final found = retrievedHosts1.any((h) => h.id == host2.id);
                expect(
                  found,
                  isFalse,
                  reason: 'Iteration $i: Hosts from server2 should not be in server1 results',
                );
              }
            },
          );

          // Get hosts for server2
          final result2 = await repository.getHostsForServer(server2.id);
          expect(result2.isRight(), isTrue);

          result2.fold(
            (failure) => fail('Should not return failure'),
            (retrievedHosts2) {
              // Should only get hosts for server2
              expect(
                retrievedHosts2.length,
                equals(hosts2Count),
                reason: 'Iteration $i: Should only get hosts for server2',
              );

              // All hosts should belong to server2
              for (final host in retrievedHosts2) {
                expect(
                  host.serverId,
                  equals(server2.id),
                  reason: 'Iteration $i: All hosts should belong to server2',
                );
              }

              // No hosts from server1 should be present
              for (final host1 in hosts1) {
                final found = retrievedHosts2.any((h) => h.id == host1.id);
                expect(
                  found,
                  isFalse,
                  reason: 'Iteration $i: Hosts from server1 should not be in server2 results',
                );
              }
            },
          );

          // Clear storage for next iteration
          await storageService.saveServers([]);
          await storageService.saveHosts([]);
        }
      },
    );
  });
}
