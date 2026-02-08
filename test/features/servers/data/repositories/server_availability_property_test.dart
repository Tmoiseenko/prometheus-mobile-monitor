import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:faker/faker.dart';
import 'package:dartz/dartz.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/repositories/server_repository.dart';
import 'package:prometheus_mobile_monitor/core/storage/local_storage_service.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/datasources/prometheus_api_client.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';

@GenerateMocks([LocalStorageService, PrometheusApiClient])
import 'server_availability_property_test.mocks.dart';

void main() {
  group('Property Test: Server Availability Check', () {
    late ServerRepository repository;
    late MockLocalStorageService mockStorageService;
    late MockPrometheusApiClient mockApiClient;
    final faker = Faker();
    final random = Random();

    setUp(() {
      mockStorageService = MockLocalStorageService();
      mockApiClient = MockPrometheusApiClient();
      repository = ServerRepository(
        storageService: mockStorageService,
        apiClient: mockApiClient,
      );
    });

    /// Helper function to generate valid HTTP/HTTPS URLs
    String generateValidUrl() {
      final schemes = ['http', 'https'];
      final scheme = schemes[random.nextInt(schemes.length)];
      
      // Generate various valid URL formats
      final formats = [
        () => '$scheme://${faker.internet.domainName()}',
        () => '$scheme://${faker.internet.domainName()}:${faker.randomGenerator.integer(65535, min: 1024)}',
        () => '$scheme://${faker.internet.ipv4Address()}',
        () => '$scheme://${faker.internet.ipv4Address()}:${faker.randomGenerator.integer(65535, min: 1024)}',
        () => '$scheme://localhost',
        () => '$scheme://localhost:${faker.randomGenerator.integer(65535, min: 1024)}',
        () => '$scheme://${faker.internet.domainName()}/path',
      ];
      
      return formats[random.nextInt(formats.length)]();
    }

    // Feature: prometheus-mobile-monitor, Property 5: Проверка доступности сервера
    // **Validates: Requirements 2.4**
    test(
      'for any saved server URL, '
      'API client should perform availability check and return boolean value or error',
      () async {
        // Run property test 100 times with different server URLs
        for (int i = 0; i < 100; i++) {
          // Generate a valid server URL
          final serverUrl = generateValidUrl();
          
          // Test case 1: Server is available (returns true)
          when(mockApiClient.checkHealth(serverUrl)).thenAnswer(
            (_) async => const Right(true),
          );
          
          final availableResult = await repository.checkServerAvailability(serverUrl);
          
          // Property 1: For available servers, should return Right(true)
          expect(
            availableResult.isRight(),
            isTrue,
            reason: 'Iteration $i: Available server should return Right\nURL: $serverUrl',
          );
          
          availableResult.fold(
            (failure) => fail('Should not fail for available server'),
            (isAvailable) {
              expect(
                isAvailable,
                isTrue,
                reason: 'Iteration $i: Available server should return true\nURL: $serverUrl',
              );
            },
          );
          
          // Verify API client was called
          verify(mockApiClient.checkHealth(serverUrl)).called(1);
          reset(mockApiClient);
          
          // Test case 2: Server is unhealthy (returns false or error)
          when(mockApiClient.checkHealth(serverUrl)).thenAnswer(
            (_) async => Left(
              ServerFailure(
                'Server returned unhealthy status: 503',
                code: '503',
              ),
            ),
          );
          
          final unhealthyResult = await repository.checkServerAvailability(serverUrl);
          
          // Property 2: For unhealthy servers, should return Left(Failure)
          expect(
            unhealthyResult.isLeft(),
            isTrue,
            reason: 'Iteration $i: Unhealthy server should return Left\nURL: $serverUrl',
          );
          
          unhealthyResult.fold(
            (failure) {
              expect(
                failure,
                isA<ServerFailure>(),
                reason: 'Iteration $i: Should return ServerFailure for unhealthy server\nURL: $serverUrl',
              );
            },
            (_) => fail('Should not succeed for unhealthy server'),
          );
          
          // Verify API client was called
          verify(mockApiClient.checkHealth(serverUrl)).called(1);
          reset(mockApiClient);
          
          // Test case 3: Network error (connection timeout, connection error, etc.)
          final networkErrors = [
            NetworkFailure('Connection timeout', code: 'TIMEOUT'),
            NetworkFailure('Connection error: Unable to reach server', code: 'CONNECTION_ERROR'),
            NetworkFailure('SSL certificate error', code: 'BAD_CERTIFICATE'),
          ];
          
          final networkError = networkErrors[random.nextInt(networkErrors.length)];
          
          when(mockApiClient.checkHealth(serverUrl)).thenAnswer(
            (_) async => Left(networkError),
          );
          
          final networkErrorResult = await repository.checkServerAvailability(serverUrl);
          
          // Property 3: For network errors, should return Left(NetworkFailure)
          expect(
            networkErrorResult.isLeft(),
            isTrue,
            reason: 'Iteration $i: Network error should return Left\nURL: $serverUrl',
          );
          
          networkErrorResult.fold(
            (failure) {
              expect(
                failure,
                isA<NetworkFailure>(),
                reason: 'Iteration $i: Should return NetworkFailure for network error\nURL: $serverUrl',
              );
            },
            (_) => fail('Should not succeed for network error'),
          );
          
          // Verify API client was called
          verify(mockApiClient.checkHealth(serverUrl)).called(1);
          reset(mockApiClient);
        }
      },
    );

    // Property: checkServerAvailability should always return Either type
    test(
      'for any server URL, '
      'checkServerAvailability should always return Either<Failure, bool> and never throw',
      () async {
        for (int i = 0; i < 100; i++) {
          final serverUrl = generateValidUrl();
          
          // Mock various responses
          final responses = <Either<Failure, bool>>[
            const Right(true),
            const Right(false),
            Left(ServerFailure('Server error', code: '500')),
            Left(NetworkFailure('Network error', code: 'TIMEOUT')),
          ];
          
          final response = responses[random.nextInt(responses.length)];
          
          when(mockApiClient.checkHealth(serverUrl)).thenAnswer(
            (_) async => response,
          );
          
          // Should not throw, always return Either
          Either<Failure, bool>? result;
          expect(
            () async {
              result = await repository.checkServerAvailability(serverUrl);
            },
            returnsNormally,
            reason: 'Iteration $i: Should not throw exception\nURL: $serverUrl',
          );
          
          await Future.delayed(Duration.zero); // Allow async to complete
          result = await repository.checkServerAvailability(serverUrl);
          
          // Result should be Either type
          expect(
            result,
            isNotNull,
            reason: 'Iteration $i: Result should not be null\nURL: $serverUrl',
          );
          
          expect(
            result!.isLeft() || result!.isRight(),
            isTrue,
            reason: 'Iteration $i: Result should be Either Left or Right\nURL: $serverUrl',
          );
          
          reset(mockApiClient);
        }
      },
    );

    // Property: Availability check should be performed for valid URLs only
    test(
      'for any invalid URL, '
      'checkServerAvailability should return ValidationFailure without calling API',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate invalid URLs
          final invalidUrls = [
            faker.internet.domainName(),
            '${faker.internet.ipv4Address()}:9090',
            'ftp://${faker.internet.domainName()}',
            'http://',
            '',
            '   ',
            'http://${faker.internet.domainName()} with spaces',
          ];
          
          final invalidUrl = invalidUrls[random.nextInt(invalidUrls.length)];
          
          final result = await repository.checkServerAvailability(invalidUrl);
          
          // Property: Should return ValidationFailure
          expect(
            result.isLeft(),
            isTrue,
            reason: 'Iteration $i: Invalid URL should return Left\nURL: $invalidUrl',
          );
          
          result.fold(
            (failure) {
              expect(
                failure,
                isA<ValidationFailure>(),
                reason: 'Iteration $i: Should return ValidationFailure\nURL: $invalidUrl',
              );
              expect(
                failure.message.toLowerCase(),
                contains('url'),
                reason: 'Iteration $i: Error message should mention URL\nURL: $invalidUrl',
              );
            },
            (_) => fail('Should not succeed with invalid URL'),
          );
          
          // Verify API client was NOT called
          verifyNever(mockApiClient.checkHealth(invalidUrl));
        }
      },
    );

    // Property: Availability check result should be consistent for same URL
    test(
      'for any server URL with same health status, '
      'multiple availability checks should return consistent results',
      () async {
        for (int i = 0; i < 100; i++) {
          final serverUrl = generateValidUrl();
          
          // Mock consistent response
          final isHealthy = random.nextBool();
          when(mockApiClient.checkHealth(serverUrl)).thenAnswer(
            (_) async => Right(isHealthy),
          );
          
          // Perform multiple checks
          final result1 = await repository.checkServerAvailability(serverUrl);
          final result2 = await repository.checkServerAvailability(serverUrl);
          final result3 = await repository.checkServerAvailability(serverUrl);
          
          // All results should be consistent
          expect(
            result1.isRight(),
            equals(result2.isRight()),
            reason: 'Iteration $i: Results should be consistent (result1 vs result2)\nURL: $serverUrl',
          );
          
          expect(
            result2.isRight(),
            equals(result3.isRight()),
            reason: 'Iteration $i: Results should be consistent (result2 vs result3)\nURL: $serverUrl',
          );
          
          // If all succeeded, values should be the same
          if (result1.isRight() && result2.isRight() && result3.isRight()) {
            result1.fold(
              (_) => fail('Should not fail'),
              (value1) {
                result2.fold(
                  (_) => fail('Should not fail'),
                  (value2) {
                    result3.fold(
                      (_) => fail('Should not fail'),
                      (value3) {
                        expect(
                          value1,
                          equals(value2),
                          reason: 'Iteration $i: Values should be consistent\nURL: $serverUrl',
                        );
                        expect(
                          value2,
                          equals(value3),
                          reason: 'Iteration $i: Values should be consistent\nURL: $serverUrl',
                        );
                      },
                    );
                  },
                );
              },
            );
          }
          
          reset(mockApiClient);
        }
      },
    );

    // Property: addServer should check availability and store the result
    test(
      'for any valid server URL, '
      'addServer should check availability and store the result in the server entity',
      () async {
        for (int i = 0; i < 100; i++) {
          final serverUrl = generateValidUrl();
          final serverName = faker.company.name();
          final isHealthy = random.nextBool();
          
          // Mock availability check
          when(mockApiClient.checkHealth(serverUrl)).thenAnswer(
            (_) async => Right(isHealthy),
          );
          
          // Mock storage
          when(mockStorageService.saveServer(any)).thenAnswer((_) async => {});
          
          final result = await repository.addServer(serverUrl, serverName);
          
          // Property: Should succeed
          expect(
            result.isRight(),
            isTrue,
            reason: 'Iteration $i: addServer should succeed\nURL: $serverUrl',
          );
          
          result.fold(
            (failure) => fail('Should not fail: ${failure.message}'),
            (server) {
              // Property: Server should have availability status from check
              expect(
                server.isAvailable,
                equals(isHealthy),
                reason: 'Iteration $i: Server availability should match health check result\nURL: $serverUrl',
              );
              
              // Property: Server should have lastChecked timestamp
              expect(
                server.lastChecked,
                isNotNull,
                reason: 'Iteration $i: Server should have lastChecked timestamp\nURL: $serverUrl',
              );
              
              // Property: lastChecked should be recent (within last minute)
              final now = DateTime.now();
              final timeDiff = now.difference(server.lastChecked!);
              expect(
                timeDiff.inMinutes,
                lessThan(1),
                reason: 'Iteration $i: lastChecked should be recent\nURL: $serverUrl',
              );
            },
          );
          
          // Verify availability check was performed
          verify(mockApiClient.checkHealth(serverUrl)).called(1);
          
          // Verify server was saved
          verify(mockStorageService.saveServer(any)).called(1);
          
          reset(mockApiClient);
          reset(mockStorageService);
        }
      },
    );

    // Property: addServer should still save server even if availability check fails
    test(
      'for any valid server URL where availability check fails, '
      'addServer should still save the server but mark it as unavailable',
      () async {
        for (int i = 0; i < 100; i++) {
          final serverUrl = generateValidUrl();
          final serverName = faker.company.name();
          
          // Mock availability check failure
          final failures = [
            NetworkFailure('Connection timeout', code: 'TIMEOUT'),
            NetworkFailure('Connection error', code: 'CONNECTION_ERROR'),
            ServerFailure('Server error', code: '500'),
          ];
          
          final failure = failures[random.nextInt(failures.length)];
          
          when(mockApiClient.checkHealth(serverUrl)).thenAnswer(
            (_) async => Left(failure),
          );
          
          // Mock storage
          when(mockStorageService.saveServer(any)).thenAnswer((_) async => {});
          
          final result = await repository.addServer(serverUrl, serverName);
          
          // Property: Should still succeed (server is saved despite unavailability)
          expect(
            result.isRight(),
            isTrue,
            reason: 'Iteration $i: addServer should succeed even if availability check fails\nURL: $serverUrl',
          );
          
          result.fold(
            (failure) => fail('Should not fail: ${failure.message}'),
            (server) {
              // Property: Server should be marked as unavailable
              expect(
                server.isAvailable,
                isFalse,
                reason: 'Iteration $i: Server should be marked as unavailable\nURL: $serverUrl',
              );
              
              // Property: Server should have lastChecked timestamp
              expect(
                server.lastChecked,
                isNotNull,
                reason: 'Iteration $i: Server should have lastChecked timestamp\nURL: $serverUrl',
              );
            },
          );
          
          // Verify availability check was attempted
          verify(mockApiClient.checkHealth(serverUrl)).called(1);
          
          // Verify server was still saved
          verify(mockStorageService.saveServer(any)).called(1);
          
          reset(mockApiClient);
          reset(mockStorageService);
        }
      },
    );

    // Property: Availability check should handle various HTTP status codes
    test(
      'for any server returning different HTTP status codes, '
      'availability check should handle them appropriately',
      () async {
        for (int i = 0; i < 100; i++) {
          final serverUrl = generateValidUrl();
          
          // Test various status codes
          final statusCodes = [200, 404, 500, 503];
          final statusCode = statusCodes[random.nextInt(statusCodes.length)];
          
          if (statusCode == 200) {
            // Healthy server
            when(mockApiClient.checkHealth(serverUrl)).thenAnswer(
              (_) async => const Right(true),
            );
            
            final result = await repository.checkServerAvailability(serverUrl);
            
            expect(
              result.isRight(),
              isTrue,
              reason: 'Iteration $i: Status 200 should return Right(true)\nURL: $serverUrl',
            );
            
            result.fold(
              (_) => fail('Should not fail for status 200'),
              (isAvailable) {
                expect(
                  isAvailable,
                  isTrue,
                  reason: 'Iteration $i: Status 200 should indicate available\nURL: $serverUrl',
                );
              },
            );
          } else {
            // Unhealthy server
            when(mockApiClient.checkHealth(serverUrl)).thenAnswer(
              (_) async => Left(
                ServerFailure(
                  'Server returned unhealthy status: $statusCode',
                  code: statusCode.toString(),
                ),
              ),
            );
            
            final result = await repository.checkServerAvailability(serverUrl);
            
            expect(
              result.isLeft(),
              isTrue,
              reason: 'Iteration $i: Status $statusCode should return Left\nURL: $serverUrl',
            );
            
            result.fold(
              (failure) {
                expect(
                  failure,
                  isA<ServerFailure>(),
                  reason: 'Iteration $i: Should return ServerFailure for status $statusCode\nURL: $serverUrl',
                );
              },
              (_) => fail('Should not succeed for status $statusCode'),
            );
          }
          
          verify(mockApiClient.checkHealth(serverUrl)).called(1);
          reset(mockApiClient);
        }
      },
    );

    // Property: Availability check should respect timeout
    test(
      'for any server URL, '
      'availability check should handle timeout errors appropriately',
      () async {
        for (int i = 0; i < 100; i++) {
          final serverUrl = generateValidUrl();
          
          // Mock timeout error
          when(mockApiClient.checkHealth(serverUrl)).thenAnswer(
            (_) async => Left(
              NetworkFailure('Connection timeout', code: 'TIMEOUT'),
            ),
          );
          
          final result = await repository.checkServerAvailability(serverUrl);
          
          // Property: Should return NetworkFailure with timeout code
          expect(
            result.isLeft(),
            isTrue,
            reason: 'Iteration $i: Timeout should return Left\nURL: $serverUrl',
          );
          
          result.fold(
            (failure) {
              expect(
                failure,
                isA<NetworkFailure>(),
                reason: 'Iteration $i: Should return NetworkFailure for timeout\nURL: $serverUrl',
              );
              expect(
                failure.code,
                equals('TIMEOUT'),
                reason: 'Iteration $i: Should have TIMEOUT code\nURL: $serverUrl',
              );
            },
            (_) => fail('Should not succeed for timeout'),
          );
          
          verify(mockApiClient.checkHealth(serverUrl)).called(1);
          reset(mockApiClient);
        }
      },
    );
  });
}
