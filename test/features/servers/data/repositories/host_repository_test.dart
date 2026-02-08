import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/core/storage/local_storage_service.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/datasources/prometheus_api_client.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/host_model.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/repositories/host_repository.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/entities/host.dart';
import 'package:uuid/uuid.dart';

import 'host_repository_test.mocks.dart';

@GenerateMocks([LocalStorageService, PrometheusApiClient, Uuid])
void main() {
  late HostRepository repository;
  late MockLocalStorageService mockStorageService;
  late MockPrometheusApiClient mockApiClient;
  late MockUuid mockUuid;

  setUp(() {
    mockStorageService = MockLocalStorageService();
    mockApiClient = MockPrometheusApiClient();
    mockUuid = MockUuid();

    repository = HostRepository(
      storageService: mockStorageService,
      apiClient: mockApiClient,
      uuid: mockUuid,
    );
  });

  group('getHostsForServer', () {
    const serverId = 'server-123';
    final testHosts = [
      HostModel(
        id: 'host-1',
        serverId: serverId,
        name: 'node-exporter',
        instance: 'localhost:9100',
        labels: {'instance': 'localhost:9100', 'job': 'node-exporter'},
      ),
      HostModel(
        id: 'host-2',
        serverId: serverId,
        name: 'prometheus',
        instance: 'localhost:9090',
        labels: {'instance': 'localhost:9090', 'job': 'prometheus'},
      ),
    ];

    test('should return list of hosts for a server from storage', () async {
      // Arrange
      when(mockStorageService.getHostsForServer(serverId))
          .thenReturn(testHosts);

      // Act
      final result = await repository.getHostsForServer(serverId);

      // Assert
      expect(result.isRight(), true);
      result.fold(
        (failure) => fail('Should not return failure'),
        (hosts) {
          expect(hosts.length, 2);
          expect(hosts[0].id, 'host-1');
          expect(hosts[0].serverId, serverId);
          expect(hosts[1].id, 'host-2');
        },
      );
      verify(mockStorageService.getHostsForServer(serverId)).called(1);
    });

    test('should return empty list when no hosts exist for server', () async {
      // Arrange
      when(mockStorageService.getHostsForServer(serverId)).thenReturn([]);

      // Act
      final result = await repository.getHostsForServer(serverId);

      // Assert
      expect(result.isRight(), true);
      result.fold(
        (failure) => fail('Should not return failure'),
        (hosts) => expect(hosts.isEmpty, true),
      );
    });

    test('should return CacheFailure when storage throws exception', () async {
      // Arrange
      when(mockStorageService.getHostsForServer(serverId))
          .thenThrow(Exception('Storage error'));

      // Act
      final result = await repository.getHostsForServer(serverId);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<CacheFailure>());
          expect(failure.message, contains('Failed to get hosts from storage'));
        },
        (hosts) => fail('Should not return success'),
      );
    });
  });

  group('fetchHostsFromPrometheus', () {
    const serverUrl = 'http://localhost:9090';

    test('should fetch and parse hosts from Prometheus targets API', () async {
      // Arrange
      final targetsResponse = [
        {
          'labels': {
            'instance': 'localhost:9100',
            'job': 'node-exporter',
            '__address__': 'localhost:9100',
          },
          'health': 'up',
        },
        {
          'labels': {
            'instance': 'localhost:9090',
            'job': 'prometheus',
            '__address__': 'localhost:9090',
          },
          'health': 'up',
        },
      ];

      when(mockApiClient.getTargets(serverUrl))
          .thenAnswer((_) async => Right(targetsResponse));
      var callCount = 0;
      when(mockUuid.v4()).thenAnswer((_) {
        callCount++;
        return callCount == 1 ? 'generated-uuid-1' : 'generated-uuid-2';
      });

      // Act
      final result = await repository.fetchHostsFromPrometheus(serverUrl);

      // Assert
      expect(result.isRight(), true);
      result.fold(
        (failure) => fail('Should not return failure'),
        (hosts) {
          expect(hosts.length, 2);
          expect(hosts[0].instance, 'localhost:9100');
          expect(hosts[0].name, 'node-exporter');
          expect(hosts[0].labels['job'], 'node-exporter');
          expect(hosts[1].instance, 'localhost:9090');
          expect(hosts[1].name, 'prometheus');
        },
      );
      verify(mockApiClient.getTargets(serverUrl)).called(1);
    });

    test('should skip targets without instance label', () async {
      // Arrange
      final targetsResponse = [
        {
          'labels': {
            'instance': 'localhost:9100',
            'job': 'node-exporter',
          },
          'health': 'up',
        },
        {
          'labels': {
            // Missing instance
            'job': 'invalid-target',
          },
          'health': 'up',
        },
      ];

      when(mockApiClient.getTargets(serverUrl))
          .thenAnswer((_) async => Right(targetsResponse));
      when(mockUuid.v4()).thenReturn('generated-uuid-1');

      // Act
      final result = await repository.fetchHostsFromPrometheus(serverUrl);

      // Assert
      expect(result.isRight(), true);
      result.fold(
        (failure) => fail('Should not return failure'),
        (hosts) {
          expect(hosts.length, 1); // Only valid target
          expect(hosts[0].instance, 'localhost:9100');
        },
      );
    });

    test('should return empty list when no valid targets exist', () async {
      // Arrange
      when(mockApiClient.getTargets(serverUrl))
          .thenAnswer((_) async => const Right([]));

      // Act
      final result = await repository.fetchHostsFromPrometheus(serverUrl);

      // Assert
      expect(result.isRight(), true);
      result.fold(
        (failure) => fail('Should not return failure'),
        (hosts) => expect(hosts.isEmpty, true),
      );
    });

    test('should return failure when API client fails', () async {
      // Arrange
      when(mockApiClient.getTargets(serverUrl))
          .thenAnswer((_) async => const Left(NetworkFailure('Connection error')));

      // Act
      final result = await repository.fetchHostsFromPrometheus(serverUrl);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<NetworkFailure>());
          expect(failure.message, 'Connection error');
        },
        (hosts) => fail('Should not return success'),
      );
    });

    test('should handle targets with missing labels gracefully', () async {
      // Arrange
      final targetsResponse = [
        {
          'labels': {
            'instance': 'localhost:9100',
            'job': 'node-exporter',
          },
          'health': 'up',
        },
        {
          // Missing labels entirely
          'health': 'up',
        },
      ];

      when(mockApiClient.getTargets(serverUrl))
          .thenAnswer((_) async => Right(targetsResponse));
      when(mockUuid.v4()).thenReturn('generated-uuid-1');

      // Act
      final result = await repository.fetchHostsFromPrometheus(serverUrl);

      // Assert
      expect(result.isRight(), true);
      result.fold(
        (failure) => fail('Should not return failure'),
        (hosts) {
          expect(hosts.length, 1); // Only valid target
          expect(hosts[0].instance, 'localhost:9100');
        },
      );
    });
  });

  group('addHost', () {
    const serverId = 'server-123';
    const hostName = 'my-server';
    const instance = 'localhost:9100';
    const hostId = 'generated-host-id';

    test('should add a new host successfully', () async {
      // Arrange
      when(mockUuid.v4()).thenReturn(hostId);
      when(mockStorageService.saveHost(any)).thenAnswer((_) async => {});

      // Act
      final result = await repository.addHost(serverId, hostName, instance);

      // Assert
      expect(result.isRight(), true);
      result.fold(
        (failure) => fail('Should not return failure'),
        (host) {
          expect(host.id, hostId);
          expect(host.serverId, serverId);
          expect(host.name, hostName);
          expect(host.instance, instance);
          expect(host.labels['instance'], instance);
          expect(host.labels['job'], hostName);
        },
      );
      verify(mockStorageService.saveHost(any)).called(1);
    });

    test('should return ValidationFailure when serverId is empty', () async {
      // Act
      final result = await repository.addHost('', hostName, instance);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<ValidationFailure>());
          expect(failure.message, 'Server ID cannot be empty');
        },
        (host) => fail('Should not return success'),
      );
      verifyNever(mockStorageService.saveHost(any));
    });

    test('should return ValidationFailure when name is empty', () async {
      // Act
      final result = await repository.addHost(serverId, '', instance);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<ValidationFailure>());
          expect(failure.message, 'Host name cannot be empty');
        },
        (host) => fail('Should not return success'),
      );
      verifyNever(mockStorageService.saveHost(any));
    });

    test('should return ValidationFailure when instance is empty', () async {
      // Act
      final result = await repository.addHost(serverId, hostName, '');

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<ValidationFailure>());
          expect(failure.message, 'Instance cannot be empty');
        },
        (host) => fail('Should not return success'),
      );
      verifyNever(mockStorageService.saveHost(any));
    });

    test('should return CacheFailure when storage fails', () async {
      // Arrange
      when(mockUuid.v4()).thenReturn(hostId);
      when(mockStorageService.saveHost(any))
          .thenThrow(Exception('Storage error'));

      // Act
      final result = await repository.addHost(serverId, hostName, instance);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<CacheFailure>());
          expect(failure.message, contains('Failed to add host'));
        },
        (host) => fail('Should not return success'),
      );
    });
  });

  group('deleteHost', () {
    const hostId = 'host-123';

    test('should delete a host successfully', () async {
      // Arrange
      when(mockStorageService.getActiveHostId()).thenReturn(null);
      when(mockStorageService.deleteHost(hostId)).thenAnswer((_) async => {});

      // Act
      final result = await repository.deleteHost(hostId);

      // Assert
      expect(result.isRight(), true);
      verify(mockStorageService.deleteHost(hostId)).called(1);
    });

    test('should clear active host when deleting the active host', () async {
      // Arrange
      when(mockStorageService.getActiveHostId()).thenReturn(hostId);
      when(mockStorageService.clearActiveHostId()).thenAnswer((_) async => {});
      when(mockStorageService.deleteHost(hostId)).thenAnswer((_) async => {});

      // Act
      final result = await repository.deleteHost(hostId);

      // Assert
      expect(result.isRight(), true);
      verify(mockStorageService.clearActiveHostId()).called(1);
      verify(mockStorageService.deleteHost(hostId)).called(1);
    });

    test('should not clear active host when deleting a different host', () async {
      // Arrange
      when(mockStorageService.getActiveHostId()).thenReturn('other-host-id');
      when(mockStorageService.deleteHost(hostId)).thenAnswer((_) async => {});

      // Act
      final result = await repository.deleteHost(hostId);

      // Assert
      expect(result.isRight(), true);
      verifyNever(mockStorageService.clearActiveHostId());
      verify(mockStorageService.deleteHost(hostId)).called(1);
    });

    test('should return CacheFailure when storage fails', () async {
      // Arrange
      when(mockStorageService.getActiveHostId()).thenReturn(null);
      when(mockStorageService.deleteHost(hostId))
          .thenThrow(Exception('Storage error'));

      // Act
      final result = await repository.deleteHost(hostId);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<CacheFailure>());
          expect(failure.message, contains('Failed to delete host'));
        },
        (_) => fail('Should not return success'),
      );
    });
  });

  group('getActiveHost', () {
    const hostId = 'host-123';
    final testHost = HostModel(
      id: hostId,
      serverId: 'server-123',
      name: 'my-server',
      instance: 'localhost:9100',
      labels: {'instance': 'localhost:9100', 'job': 'my-server'},
    );

    test('should return active host when set', () async {
      // Arrange
      when(mockStorageService.getActiveHostId()).thenReturn(hostId);
      when(mockStorageService.getHost(hostId)).thenReturn(testHost);

      // Act
      final result = await repository.getActiveHost();

      // Assert
      expect(result.isRight(), true);
      result.fold(
        (failure) => fail('Should not return failure'),
        (host) {
          expect(host, isNotNull);
          expect(host!.id, hostId);
          expect(host.name, 'my-server');
        },
      );
    });

    test('should return null when no active host is set', () async {
      // Arrange
      when(mockStorageService.getActiveHostId()).thenReturn(null);

      // Act
      final result = await repository.getActiveHost();

      // Assert
      expect(result.isRight(), true);
      result.fold(
        (failure) => fail('Should not return failure'),
        (host) => expect(host, isNull),
      );
      verifyNever(mockStorageService.getHost(any));
    });

    test('should return CacheFailure when storage fails', () async {
      // Arrange
      when(mockStorageService.getActiveHostId())
          .thenThrow(Exception('Storage error'));

      // Act
      final result = await repository.getActiveHost();

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<CacheFailure>());
          expect(failure.message, contains('Failed to get active host'));
        },
        (host) => fail('Should not return success'),
      );
    });
  });

  group('setActiveHost', () {
    const hostId = 'host-123';
    final testHost = HostModel(
      id: hostId,
      serverId: 'server-123',
      name: 'my-server',
      instance: 'localhost:9100',
      labels: {'instance': 'localhost:9100', 'job': 'my-server'},
    );

    test('should set active host successfully', () async {
      // Arrange
      when(mockStorageService.getHost(hostId)).thenReturn(testHost);
      when(mockStorageService.saveActiveHostId(hostId))
          .thenAnswer((_) async => {});

      // Act
      final result = await repository.setActiveHost(hostId);

      // Assert
      expect(result.isRight(), true);
      verify(mockStorageService.getHost(hostId)).called(1);
      verify(mockStorageService.saveActiveHostId(hostId)).called(1);
    });

    test('should return ValidationFailure when host does not exist', () async {
      // Arrange
      when(mockStorageService.getHost(hostId)).thenReturn(null);

      // Act
      final result = await repository.setActiveHost(hostId);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<ValidationFailure>());
          expect(failure.message, contains('Host with ID $hostId not found'));
        },
        (_) => fail('Should not return success'),
      );
      verifyNever(mockStorageService.saveActiveHostId(any));
    });

    test('should return CacheFailure when storage fails', () async {
      // Arrange
      when(mockStorageService.getHost(hostId)).thenReturn(testHost);
      when(mockStorageService.saveActiveHostId(hostId))
          .thenThrow(Exception('Storage error'));

      // Act
      final result = await repository.setActiveHost(hostId);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<CacheFailure>());
          expect(failure.message, contains('Failed to set active host'));
        },
        (_) => fail('Should not return success'),
      );
    });
  });
}
