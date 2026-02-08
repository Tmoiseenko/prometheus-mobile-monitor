import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/core/storage/local_storage_service.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/datasources/prometheus_api_client.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/prometheus_server_model.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/repositories/server_repository.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/entities/prometheus_server.dart';
import 'package:uuid/uuid.dart';

@GenerateMocks([LocalStorageService, PrometheusApiClient, Uuid])
import 'server_repository_test.mocks.dart';

void main() {
  late ServerRepository repository;
  late MockLocalStorageService mockStorageService;
  late MockPrometheusApiClient mockApiClient;
  late MockUuid mockUuid;

  setUp(() {
    mockStorageService = MockLocalStorageService();
    mockApiClient = MockPrometheusApiClient();
    mockUuid = MockUuid();
    repository = ServerRepository(
      storageService: mockStorageService,
      apiClient: mockApiClient,
      uuid: mockUuid,
    );
  });

  group('getServers', () {
    test('should return list of servers from storage', () async {
      // Arrange
      final servers = [
        PrometheusServerModel(
          id: '1',
          url: 'http://localhost:9090',
          name: 'Test Server',
          isAvailable: true,
          lastChecked: DateTime.now(),
        ),
      ];
      when(mockStorageService.getServers()).thenReturn(servers);

      // Act
      final result = await repository.getServers();

      // Assert
      expect(result.isRight(), true);
      result.fold(
        (failure) => fail('Should not return failure'),
        (serverList) {
          expect(serverList.length, 1);
          expect(serverList[0].id, '1');
          expect(serverList[0].url, 'http://localhost:9090');
        },
      );
      verify(mockStorageService.getServers()).called(1);
    });

    test('should return empty list when no servers exist', () async {
      // Arrange
      when(mockStorageService.getServers()).thenReturn([]);

      // Act
      final result = await repository.getServers();

      // Assert
      expect(result.isRight(), true);
      result.fold(
        (failure) => fail('Should not return failure'),
        (serverList) => expect(serverList.isEmpty, true),
      );
    });

    test('should return CacheFailure when storage throws exception', () async {
      // Arrange
      when(mockStorageService.getServers()).thenThrow(Exception('Storage error'));

      // Act
      final result = await repository.getServers();

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<CacheFailure>());
          expect(failure.message, contains('Failed to get servers from storage'));
        },
        (servers) => fail('Should not return success'),
      );
    });
  });

  group('addServer', () {
    const testUrl = 'http://localhost:9090';
    const testName = 'Test Server';
    const testId = 'test-uuid-123';

    test('should add server successfully when server is available', () async {
      // Arrange
      when(mockUuid.v4()).thenReturn(testId);
      when(mockApiClient.checkHealth(testUrl)).thenAnswer(
        (_) async => const Right(true),
      );
      when(mockStorageService.saveServer(any)).thenAnswer((_) async => {});

      // Act
      final result = await repository.addServer(testUrl, testName);

      // Assert
      expect(result.isRight(), true);
      result.fold(
        (failure) => fail('Should not return failure'),
        (server) {
          expect(server.id, testId);
          expect(server.url, testUrl);
          expect(server.name, testName);
          expect(server.isAvailable, true);
          expect(server.lastChecked, isNotNull);
        },
      );
      verify(mockUuid.v4()).called(1);
      verify(mockApiClient.checkHealth(testUrl)).called(1);
      verify(mockStorageService.saveServer(any)).called(1);
    });

    test('should add server with isAvailable=false when health check fails', () async {
      // Arrange
      when(mockUuid.v4()).thenReturn(testId);
      when(mockApiClient.checkHealth(testUrl)).thenAnswer(
        (_) async => const Left(NetworkFailure('Connection failed')),
      );
      when(mockStorageService.saveServer(any)).thenAnswer((_) async => {});

      // Act
      final result = await repository.addServer(testUrl, testName);

      // Assert
      expect(result.isRight(), true);
      result.fold(
        (failure) => fail('Should not return failure'),
        (server) {
          expect(server.id, testId);
          expect(server.isAvailable, false);
        },
      );
    });

    test('should return ValidationFailure for invalid URL (no scheme)', () async {
      // Arrange
      const invalidUrl = 'localhost:9090';

      // Act
      final result = await repository.addServer(invalidUrl, testName);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<ValidationFailure>());
          expect(failure.message, contains('Invalid URL format'));
        },
        (server) => fail('Should not return success'),
      );
      verifyNever(mockUuid.v4());
      verifyNever(mockApiClient.checkHealth(any));
      verifyNever(mockStorageService.saveServer(any));
    });

    test('should return ValidationFailure for invalid URL (wrong scheme)', () async {
      // Arrange
      const invalidUrl = 'ftp://localhost:9090';

      // Act
      final result = await repository.addServer(invalidUrl, testName);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<ValidationFailure>());
          expect(failure.message, contains('Invalid URL format'));
        },
        (server) => fail('Should not return success'),
      );
    });

    test('should return ValidationFailure for empty URL', () async {
      // Arrange
      const invalidUrl = '';

      // Act
      final result = await repository.addServer(invalidUrl, testName);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) => expect(failure, isA<ValidationFailure>()),
        (server) => fail('Should not return success'),
      );
    });

    test('should return CacheFailure when storage fails', () async {
      // Arrange
      when(mockUuid.v4()).thenReturn(testId);
      when(mockApiClient.checkHealth(testUrl)).thenAnswer(
        (_) async => const Right(true),
      );
      when(mockStorageService.saveServer(any)).thenThrow(Exception('Storage error'));

      // Act
      final result = await repository.addServer(testUrl, testName);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<CacheFailure>());
          expect(failure.message, contains('Failed to add server'));
        },
        (server) => fail('Should not return success'),
      );
    });
  });

  group('updateServer', () {
    test('should update server successfully', () async {
      // Arrange
      final server = PrometheusServer(
        id: '1',
        url: 'http://localhost:9090',
        name: 'Updated Server',
        isAvailable: true,
        lastChecked: DateTime.now(),
      );
      when(mockStorageService.saveServer(any)).thenAnswer((_) async => {});

      // Act
      final result = await repository.updateServer(server);

      // Assert
      expect(result.isRight(), true);
      verify(mockStorageService.saveServer(any)).called(1);
    });

    test('should return ValidationFailure for invalid URL', () async {
      // Arrange
      final server = PrometheusServer(
        id: '1',
        url: 'invalid-url',
        name: 'Test Server',
        isAvailable: true,
      );

      // Act
      final result = await repository.updateServer(server);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<ValidationFailure>());
          expect(failure.message, contains('Invalid URL format'));
        },
        (_) => fail('Should not return success'),
      );
      verifyNever(mockStorageService.saveServer(any));
    });

    test('should return CacheFailure when storage fails', () async {
      // Arrange
      final server = PrometheusServer(
        id: '1',
        url: 'http://localhost:9090',
        name: 'Test Server',
        isAvailable: true,
      );
      when(mockStorageService.saveServer(any)).thenThrow(Exception('Storage error'));

      // Act
      final result = await repository.updateServer(server);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<CacheFailure>());
          expect(failure.message, contains('Failed to update server'));
        },
        (_) => fail('Should not return success'),
      );
    });
  });

  group('deleteServer', () {
    test('should delete server successfully', () async {
      // Arrange
      const serverId = '1';
      when(mockStorageService.deleteServer(serverId)).thenAnswer((_) async => {});

      // Act
      final result = await repository.deleteServer(serverId);

      // Assert
      expect(result.isRight(), true);
      verify(mockStorageService.deleteServer(serverId)).called(1);
    });

    test('should return CacheFailure when storage fails', () async {
      // Arrange
      const serverId = '1';
      when(mockStorageService.deleteServer(serverId))
          .thenThrow(Exception('Storage error'));

      // Act
      final result = await repository.deleteServer(serverId);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<CacheFailure>());
          expect(failure.message, contains('Failed to delete server'));
        },
        (_) => fail('Should not return success'),
      );
    });
  });

  group('checkServerAvailability', () {
    const testUrl = 'http://localhost:9090';

    test('should return true when server is available', () async {
      // Arrange
      when(mockApiClient.checkHealth(testUrl)).thenAnswer(
        (_) async => const Right(true),
      );

      // Act
      final result = await repository.checkServerAvailability(testUrl);

      // Assert
      expect(result.isRight(), true);
      result.fold(
        (failure) => fail('Should not return failure'),
        (isAvailable) => expect(isAvailable, true),
      );
      verify(mockApiClient.checkHealth(testUrl)).called(1);
    });

    test('should return false when server is unavailable', () async {
      // Arrange
      when(mockApiClient.checkHealth(testUrl)).thenAnswer(
        (_) async => const Right(false),
      );

      // Act
      final result = await repository.checkServerAvailability(testUrl);

      // Assert
      expect(result.isRight(), true);
      result.fold(
        (failure) => fail('Should not return failure'),
        (isAvailable) => expect(isAvailable, false),
      );
    });

    test('should return NetworkFailure when API client fails', () async {
      // Arrange
      when(mockApiClient.checkHealth(testUrl)).thenAnswer(
        (_) async => const Left(NetworkFailure('Connection timeout')),
      );

      // Act
      final result = await repository.checkServerAvailability(testUrl);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<NetworkFailure>());
          expect(failure.message, contains('Connection timeout'));
        },
        (isAvailable) => fail('Should not return success'),
      );
    });

    test('should return ValidationFailure for invalid URL', () async {
      // Arrange
      const invalidUrl = 'not-a-url';

      // Act
      final result = await repository.checkServerAvailability(invalidUrl);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<ValidationFailure>());
          expect(failure.message, contains('Invalid URL format'));
        },
        (isAvailable) => fail('Should not return success'),
      );
      verifyNever(mockApiClient.checkHealth(any));
    });
  });

  group('URL validation', () {
    test('should accept valid HTTP URLs', () async {
      // Arrange
      const validUrl = 'http://localhost:9090';
      when(mockUuid.v4()).thenReturn('test-id');
      when(mockApiClient.checkHealth(validUrl)).thenAnswer(
        (_) async => const Right(true),
      );
      when(mockStorageService.saveServer(any)).thenAnswer((_) async => {});

      // Act
      final result = await repository.addServer(validUrl, 'Test');

      // Assert
      expect(result.isRight(), true);
    });

    test('should accept valid HTTPS URLs', () async {
      // Arrange
      const validUrl = 'https://prometheus.example.com';
      when(mockUuid.v4()).thenReturn('test-id');
      when(mockApiClient.checkHealth(validUrl)).thenAnswer(
        (_) async => const Right(true),
      );
      when(mockStorageService.saveServer(any)).thenAnswer((_) async => {});

      // Act
      final result = await repository.addServer(validUrl, 'Test');

      // Assert
      expect(result.isRight(), true);
    });

    test('should accept URLs with ports', () async {
      // Arrange
      const validUrl = 'http://192.168.1.100:9090';
      when(mockUuid.v4()).thenReturn('test-id');
      when(mockApiClient.checkHealth(validUrl)).thenAnswer(
        (_) async => const Right(true),
      );
      when(mockStorageService.saveServer(any)).thenAnswer((_) async => {});

      // Act
      final result = await repository.addServer(validUrl, 'Test');

      // Assert
      expect(result.isRight(), true);
    });

    test('should accept URLs with paths', () async {
      // Arrange
      const validUrl = 'http://example.com/prometheus';
      when(mockUuid.v4()).thenReturn('test-id');
      when(mockApiClient.checkHealth(validUrl)).thenAnswer(
        (_) async => const Right(true),
      );
      when(mockStorageService.saveServer(any)).thenAnswer((_) async => {});

      // Act
      final result = await repository.addServer(validUrl, 'Test');

      // Assert
      expect(result.isRight(), true);
    });

    test('should reject URLs without scheme', () async {
      // Arrange
      const invalidUrl = 'localhost:9090';

      // Act
      final result = await repository.addServer(invalidUrl, 'Test');

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) => expect(failure, isA<ValidationFailure>()),
        (_) => fail('Should not return success'),
      );
    });

    test('should reject URLs with invalid scheme', () async {
      // Arrange
      const invalidUrl = 'ftp://localhost:9090';

      // Act
      final result = await repository.addServer(invalidUrl, 'Test');

      // Assert
      expect(result.isLeft(), true);
    });

    test('should reject malformed URLs', () async {
      // Arrange
      const invalidUrl = 'http://';

      // Act
      final result = await repository.addServer(invalidUrl, 'Test');

      // Assert
      expect(result.isLeft(), true);
    });
  });
}
