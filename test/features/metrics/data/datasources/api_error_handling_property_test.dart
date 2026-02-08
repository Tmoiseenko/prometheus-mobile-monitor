import 'dart:math';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:faker/faker.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/datasources/prometheus_api_client.dart';

void main() {
  group('Property Test: API Error Handling', () {
    final faker = Faker();
    final random = Random();

    late Dio dio;
    late DioAdapter dioAdapter;
    late PrometheusApiClient apiClient;

    setUp(() {
      dio = Dio();
      dioAdapter = DioAdapter(dio: dio);
      apiClient = PrometheusApiClient(dio: dio);
    });

    /// Helper function to generate random server URL
    String generateRandomServerUrl() {
      final protocols = ['http', 'https'];
      final protocol = protocols[random.nextInt(protocols.length)];
      final host = faker.internet.domainName();
      final port = faker.randomGenerator.integer(65535, min: 1024);
      return '$protocol://$host:$port';
    }

    /// Helper function to generate random PromQL query
    String generateRandomPromQL() {
      final queries = [
        'up',
        'node_cpu_seconds_total',
        'rate(node_cpu_seconds_total[5m])',
        'node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes',
        'sum(rate(http_requests_total[5m]))',
      ];
      return queries[random.nextInt(queries.length)];
    }

    /// Helper function to generate random HTTP error status code
    int generateRandomErrorStatusCode() {
      final errorCodes = [
        400, // Bad Request
        401, // Unauthorized
        403, // Forbidden
        404, // Not Found
        422, // Unprocessable Entity
        429, // Too Many Requests
        500, // Internal Server Error
        502, // Bad Gateway
        503, // Service Unavailable
        504, // Gateway Timeout
      ];
      return errorCodes[random.nextInt(errorCodes.length)];
    }

    /// Helper function to generate Prometheus error response
    Map<String, dynamic> generatePrometheusErrorResponse() {
      final errorTypes = [
        'bad_data',
        'timeout',
        'canceled',
        'exec_error',
        'internal',
      ];
      final errorMessages = [
        'invalid PromQL expression',
        'query timeout exceeded',
        'query was canceled',
        'execution error',
        'internal server error',
      ];

      final index = random.nextInt(errorTypes.length);

      return {
        'status': 'error',
        'errorType': errorTypes[index],
        'error': errorMessages[index],
      };
    }

    /// Helper function to verify that result is a Left with Failure
    void verifyIsLeftWithFailure(dynamic result, String context) {
      expect(
        result.isLeft(),
        isTrue,
        reason: '$context: Result should be Left (error)',
      );

      result.fold(
        (failure) {
          expect(
            failure,
            isA<Failure>(),
            reason: '$context: Left value should be a Failure',
          );
        },
        (_) {
          fail('$context: Should not be Right');
        },
      );
    }

    /// Helper function to verify Failure has a message
    void verifyFailureHasMessage(Failure failure, String context) {
      expect(
        failure.message,
        isNotEmpty,
        reason: '$context: Failure should have a non-empty message',
      );
    }

    // Feature: prometheus-mobile-monitor, Property 19: Обработка ошибок API
    // **Validates: Requirements 8.4**
    test(
      'for any 4xx error returned by Prometheus server, '
      'API client should return Either.Left with ServerFailure '
      'and not throw an exception',
      () async {
        // Run property test 100 times with different 4xx errors
        for (int i = 0; i < 100; i++) {
          final serverUrl = generateRandomServerUrl();
          final promQL = generateRandomPromQL();

          // Generate 4xx error code
          final statusCode = 400 + random.nextInt(100); // 400-499
          final errorMessage = faker.lorem.sentence();

          // Mock the HTTP response with 4xx error
          dioAdapter.onGet(
            '$serverUrl/api/v1/query',
            (server) => server.reply(
              statusCode,
              {
                'status': 'error',
                'errorType': 'bad_data',
                'error': errorMessage,
              },
            ),
          );

          // Execute query
          final result = await apiClient.query(serverUrl, promQL);

          // Property 1: Should return Left (error)
          verifyIsLeftWithFailure(
            result,
            'Iteration $i (4xx error $statusCode)',
          );

          // Property 2: Should be ServerFailure
          result.fold(
            (failure) {
              expect(
                failure,
                isA<ServerFailure>(),
                reason: 'Iteration $i: 4xx error should produce ServerFailure',
              );

              // Property 3: Failure should have a message
              verifyFailureHasMessage(
                failure,
                'Iteration $i (4xx error $statusCode)',
              );

              // Property 4: Failure should have a code
              expect(
                failure.code,
                isNotNull,
                reason: 'Iteration $i: ServerFailure should have a code',
              );
            },
            (_) => fail('Should not be Right'),
          );

          // Reset adapter for next iteration
          dioAdapter = DioAdapter(dio: dio);
        }
      },
    );

    test(
      'for any 5xx error returned by Prometheus server, '
      'API client should return Either.Left with ServerFailure '
      'and not throw an exception',
      () async {
        // Run property test 100 times with different 5xx errors
        for (int i = 0; i < 100; i++) {
          final serverUrl = generateRandomServerUrl();
          final promQL = generateRandomPromQL();

          // Generate 5xx error code
          final statusCode = 500 + random.nextInt(100); // 500-599
          final errorMessage = faker.lorem.sentence();

          // Mock the HTTP response with 5xx error
          dioAdapter.onGet(
            '$serverUrl/api/v1/query',
            (server) => server.reply(
              statusCode,
              {
                'status': 'error',
                'errorType': 'internal',
                'error': errorMessage,
              },
            ),
          );

          // Execute query
          final result = await apiClient.query(serverUrl, promQL);

          // Property 1: Should return Left (error)
          verifyIsLeftWithFailure(
            result,
            'Iteration $i (5xx error $statusCode)',
          );

          // Property 2: Should be ServerFailure
          result.fold(
            (failure) {
              expect(
                failure,
                isA<ServerFailure>(),
                reason: 'Iteration $i: 5xx error should produce ServerFailure',
              );

              // Property 3: Failure should have a message
              verifyFailureHasMessage(
                failure,
                'Iteration $i (5xx error $statusCode)',
              );

              // Property 4: Failure should have a code
              expect(
                failure.code,
                isNotNull,
                reason: 'Iteration $i: ServerFailure should have a code',
              );
            },
            (_) => fail('Should not be Right'),
          );

          // Reset adapter for next iteration
          dioAdapter = DioAdapter(dio: dio);
        }
      },
    );

    test(
      'for any Prometheus error response (status: error), '
      'API client should return Either.Left with ServerFailure '
      'containing the error description',
      () async {
        // Run property test 100 times with different Prometheus errors
        for (int i = 0; i < 100; i++) {
          final serverUrl = generateRandomServerUrl();
          final promQL = generateRandomPromQL();

          // Generate Prometheus error response
          final errorResponse = generatePrometheusErrorResponse();

          // Mock the HTTP response with 200 but error status
          dioAdapter.onGet(
            '$serverUrl/api/v1/query',
            (server) => server.reply(200, errorResponse),
          );

          // Execute query
          final result = await apiClient.query(serverUrl, promQL);

          // Property 1: Should return Left (error)
          verifyIsLeftWithFailure(
            result,
            'Iteration $i (Prometheus error)',
          );

          // Property 2: Should be ServerFailure
          result.fold(
            (failure) {
              expect(
                failure,
                isA<ServerFailure>(),
                reason: 'Iteration $i: Prometheus error should produce ServerFailure',
              );

              // Property 3: Failure message should contain error description
              final expectedError = errorResponse['error'] as String;
              expect(
                failure.message,
                contains(expectedError),
                reason: 'Iteration $i: Failure message should contain Prometheus error',
              );

              // Property 4: Failure code should contain error type
              final expectedErrorType = errorResponse['errorType'] as String;
              expect(
                failure.code,
                equals(expectedErrorType),
                reason: 'Iteration $i: Failure code should be error type',
              );
            },
            (_) => fail('Should not be Right'),
          );

          // Reset adapter for next iteration
          dioAdapter = DioAdapter(dio: dio);
        }
      },
    );

    test(
      'for any network timeout error, '
      'API client should return Either.Left with NetworkFailure '
      'and not throw an exception',
      () async {
        // Run property test 100 times with different timeout scenarios
        for (int i = 0; i < 100; i++) {
          final serverUrl = generateRandomServerUrl();
          final promQL = generateRandomPromQL();

          // Mock timeout error
          dioAdapter.onGet(
            '$serverUrl/api/v1/query',
            (server) => server.throws(
              408,
              DioException.connectionTimeout(
                timeout: const Duration(seconds: 10),
                requestOptions: RequestOptions(path: '$serverUrl/api/v1/query'),
              ),
            ),
          );

          // Execute query
          final result = await apiClient.query(serverUrl, promQL);

          // Property 1: Should return Left (error)
          verifyIsLeftWithFailure(
            result,
            'Iteration $i (timeout)',
          );

          // Property 2: Should be NetworkFailure
          result.fold(
            (failure) {
              expect(
                failure,
                isA<NetworkFailure>(),
                reason: 'Iteration $i: Timeout should produce NetworkFailure',
              );

              // Property 3: Failure should have a message
              verifyFailureHasMessage(
                failure,
                'Iteration $i (timeout)',
              );

              // Property 4: Failure code should indicate timeout
              expect(
                failure.code,
                equals('TIMEOUT'),
                reason: 'Iteration $i: Timeout failure should have TIMEOUT code',
              );
            },
            (_) => fail('Should not be Right'),
          );

          // Reset adapter for next iteration
          dioAdapter = DioAdapter(dio: dio);
        }
      },
    );

    test(
      'for any connection error (server unreachable), '
      'API client should return Either.Left with NetworkFailure '
      'and not throw an exception',
      () async {
        // Run property test 100 times with different connection errors
        for (int i = 0; i < 100; i++) {
          final serverUrl = generateRandomServerUrl();
          final promQL = generateRandomPromQL();

          // Mock connection error
          dioAdapter.onGet(
            '$serverUrl/api/v1/query',
            (server) => server.throws(
              0,
              DioException.connectionError(
                reason: 'Connection refused',
                requestOptions: RequestOptions(path: '$serverUrl/api/v1/query'),
              ),
            ),
          );

          // Execute query
          final result = await apiClient.query(serverUrl, promQL);

          // Property 1: Should return Left (error)
          verifyIsLeftWithFailure(
            result,
            'Iteration $i (connection error)',
          );

          // Property 2: Should be NetworkFailure
          result.fold(
            (failure) {
              expect(
                failure,
                isA<NetworkFailure>(),
                reason: 'Iteration $i: Connection error should produce NetworkFailure',
              );

              // Property 3: Failure should have a message
              verifyFailureHasMessage(
                failure,
                'Iteration $i (connection error)',
              );

              // Property 4: Failure code should indicate connection error
              expect(
                failure.code,
                equals('CONNECTION_ERROR'),
                reason: 'Iteration $i: Connection failure should have CONNECTION_ERROR code',
              );
            },
            (_) => fail('Should not be Right'),
          );

          // Reset adapter for next iteration
          dioAdapter = DioAdapter(dio: dio);
        }
      },
    );

    test(
      'for any cancelled request, '
      'API client should return Either.Left with NetworkFailure '
      'and not throw an exception',
      () async {
        // Run property test 100 times with different cancellation scenarios
        for (int i = 0; i < 100; i++) {
          final serverUrl = generateRandomServerUrl();
          final promQL = generateRandomPromQL();

          // Mock cancelled request
          dioAdapter.onGet(
            '$serverUrl/api/v1/query',
            (server) => server.throws(
              0,
              DioException.requestCancelled(
                reason: 'Request cancelled',
                requestOptions: RequestOptions(path: '$serverUrl/api/v1/query'),
              ),
            ),
          );

          // Execute query
          final result = await apiClient.query(serverUrl, promQL);

          // Property 1: Should return Left (error)
          verifyIsLeftWithFailure(
            result,
            'Iteration $i (cancelled)',
          );

          // Property 2: Should be NetworkFailure
          result.fold(
            (failure) {
              expect(
                failure,
                isA<NetworkFailure>(),
                reason: 'Iteration $i: Cancelled request should produce NetworkFailure',
              );

              // Property 3: Failure should have a message
              verifyFailureHasMessage(
                failure,
                'Iteration $i (cancelled)',
              );

              // Property 4: Failure code should indicate cancellation
              expect(
                failure.code,
                equals('CANCELLED'),
                reason: 'Iteration $i: Cancelled failure should have CANCELLED code',
              );
            },
            (_) => fail('Should not be Right'),
          );

          // Reset adapter for next iteration
          dioAdapter = DioAdapter(dio: dio);
        }
      },
    );

    test(
      'for any error type, '
      'API client should never throw an exception but always return Either',
      () async {
        // Run property test 100 times with random error types
        for (int i = 0; i < 100; i++) {
          final serverUrl = generateRandomServerUrl();
          final promQL = generateRandomPromQL();

          // Randomly choose error type
          final errorType = random.nextInt(6);

          switch (errorType) {
            case 0: // 4xx error
              final statusCode = 400 + random.nextInt(100);
              dioAdapter.onGet(
                '$serverUrl/api/v1/query',
                (server) => server.reply(statusCode, {'error': 'Client error'}),
              );
              break;

            case 1: // 5xx error
              final statusCode = 500 + random.nextInt(100);
              dioAdapter.onGet(
                '$serverUrl/api/v1/query',
                (server) => server.reply(statusCode, {'error': 'Server error'}),
              );
              break;

            case 2: // Prometheus error
              dioAdapter.onGet(
                '$serverUrl/api/v1/query',
                (server) => server.reply(200, generatePrometheusErrorResponse()),
              );
              break;

            case 3: // Timeout
              dioAdapter.onGet(
                '$serverUrl/api/v1/query',
                (server) => server.throws(
                  408,
                  DioException.connectionTimeout(
                    timeout: const Duration(seconds: 10),
                    requestOptions: RequestOptions(path: '$serverUrl/api/v1/query'),
                  ),
                ),
              );
              break;

            case 4: // Connection error
              dioAdapter.onGet(
                '$serverUrl/api/v1/query',
                (server) => server.throws(
                  0,
                  DioException.connectionError(
                    reason: 'Connection refused',
                    requestOptions: RequestOptions(path: '$serverUrl/api/v1/query'),
                  ),
                ),
              );
              break;

            case 5: // Cancelled
              dioAdapter.onGet(
                '$serverUrl/api/v1/query',
                (server) => server.throws(
                  0,
                  DioException.requestCancelled(
                    reason: 'Request cancelled',
                    requestOptions: RequestOptions(path: '$serverUrl/api/v1/query'),
                  ),
                ),
              );
              break;
          }

          // Execute query - should not throw
          expect(
            () async => await apiClient.query(serverUrl, promQL),
            returnsNormally,
            reason: 'Iteration $i (error type $errorType): Should not throw exception',
          );

          final result = await apiClient.query(serverUrl, promQL);

          // Property: Should always return Left with Failure
          verifyIsLeftWithFailure(
            result,
            'Iteration $i (error type $errorType)',
          );

          result.fold(
            (failure) {
              // Should be either NetworkFailure or ServerFailure
              expect(
                failure,
                anyOf(isA<NetworkFailure>(), isA<ServerFailure>()),
                reason: 'Iteration $i: Should be NetworkFailure or ServerFailure',
              );
            },
            (_) => fail('Should not be Right'),
          );

          // Reset adapter for next iteration
          dioAdapter = DioAdapter(dio: dio);
        }
      },
    );

    test(
      'for any error in queryRange method, '
      'API client should return Either.Left with appropriate Failure '
      'and not throw an exception',
      () async {
        // Run property test 100 times with different errors in queryRange
        for (int i = 0; i < 100; i++) {
          final serverUrl = generateRandomServerUrl();
          final promQL = generateRandomPromQL();
          final start = faker.date.dateTime(minYear: 2020, maxYear: 2024);
          final end = start.add(Duration(hours: random.nextInt(24) + 1));
          final step = '${random.nextInt(60) + 1}s';

          // Generate random error
          final statusCode = generateRandomErrorStatusCode();

          // Mock the HTTP response with error
          dioAdapter.onGet(
            '$serverUrl/api/v1/query_range',
            (server) => server.reply(
              statusCode,
              {
                'status': 'error',
                'errorType': 'exec_error',
                'error': faker.lorem.sentence(),
              },
            ),
          );

          // Execute queryRange
          final result = await apiClient.queryRange(
            serverUrl,
            promQL,
            start: start,
            end: end,
            step: step,
          );

          // Property 1: Should return Left (error)
          verifyIsLeftWithFailure(
            result,
            'Iteration $i (queryRange error $statusCode)',
          );

          // Property 2: Should be ServerFailure
          result.fold(
            (failure) {
              expect(
                failure,
                isA<ServerFailure>(),
                reason: 'Iteration $i: queryRange error should produce ServerFailure',
              );

              // Property 3: Failure should have a message
              verifyFailureHasMessage(
                failure,
                'Iteration $i (queryRange error $statusCode)',
              );
            },
            (_) => fail('Should not be Right'),
          );

          // Reset adapter for next iteration
          dioAdapter = DioAdapter(dio: dio);
        }
      },
    );

    test(
      'for any error in checkHealth method, '
      'API client should return Either.Left with appropriate Failure '
      'and not throw an exception',
      () async {
        // Run property test 100 times with different errors in checkHealth
        for (int i = 0; i < 100; i++) {
          final serverUrl = generateRandomServerUrl();

          // Randomly choose error type
          final errorType = random.nextInt(3);

          switch (errorType) {
            case 0: // Non-200 status
              final statusCode = generateRandomErrorStatusCode();
              dioAdapter.onGet(
                '$serverUrl/-/healthy',
                (server) => server.reply(statusCode, 'Unhealthy'),
              );
              break;

            case 1: // Timeout
              dioAdapter.onGet(
                '$serverUrl/-/healthy',
                (server) => server.throws(
                  408,
                  DioException.connectionTimeout(
                    timeout: const Duration(seconds: 10),
                    requestOptions: RequestOptions(path: '$serverUrl/-/healthy'),
                  ),
                ),
              );
              break;

            case 2: // Connection error
              dioAdapter.onGet(
                '$serverUrl/-/healthy',
                (server) => server.throws(
                  0,
                  DioException.connectionError(
                    reason: 'Connection refused',
                    requestOptions: RequestOptions(path: '$serverUrl/-/healthy'),
                  ),
                ),
              );
              break;
          }

          // Execute checkHealth
          final result = await apiClient.checkHealth(serverUrl);

          // Property 1: Should return Left (error)
          verifyIsLeftWithFailure(
            result,
            'Iteration $i (checkHealth error type $errorType)',
          );

          // Property 2: Should be either NetworkFailure or ServerFailure
          result.fold(
            (failure) {
              expect(
                failure,
                anyOf(isA<NetworkFailure>(), isA<ServerFailure>()),
                reason: 'Iteration $i: checkHealth error should produce NetworkFailure or ServerFailure',
              );

              // Property 3: Failure should have a message
              verifyFailureHasMessage(
                failure,
                'Iteration $i (checkHealth error type $errorType)',
              );
            },
            (_) => fail('Should not be Right'),
          );

          // Reset adapter for next iteration
          dioAdapter = DioAdapter(dio: dio);
        }
      },
    );

    test(
      'for any error in getTargets method, '
      'API client should return Either.Left with appropriate Failure '
      'and not throw an exception',
      () async {
        // Run property test 100 times with different errors in getTargets
        for (int i = 0; i < 100; i++) {
          final serverUrl = generateRandomServerUrl();

          // Generate random error
          final statusCode = generateRandomErrorStatusCode();

          // Mock the HTTP response with error
          dioAdapter.onGet(
            '$serverUrl/api/v1/targets',
            (server) => server.reply(
              statusCode,
              {
                'status': 'error',
                'errorType': 'internal',
                'error': faker.lorem.sentence(),
              },
            ),
          );

          // Execute getTargets
          final result = await apiClient.getTargets(serverUrl);

          // Property 1: Should return Left (error)
          verifyIsLeftWithFailure(
            result,
            'Iteration $i (getTargets error $statusCode)',
          );

          // Property 2: Should be ServerFailure
          result.fold(
            (failure) {
              expect(
                failure,
                isA<ServerFailure>(),
                reason: 'Iteration $i: getTargets error should produce ServerFailure',
              );

              // Property 3: Failure should have a message
              verifyFailureHasMessage(
                failure,
                'Iteration $i (getTargets error $statusCode)',
              );
            },
            (_) => fail('Should not be Right'),
          );

          // Reset adapter for next iteration
          dioAdapter = DioAdapter(dio: dio);
        }
      },
    );

    test(
      'for any error, the Failure message should be descriptive and helpful',
      () async {
        // Run property test 100 times verifying error messages are descriptive
        for (int i = 0; i < 100; i++) {
          final serverUrl = generateRandomServerUrl();
          final promQL = generateRandomPromQL();

          // Generate random error with specific message
          final statusCode = generateRandomErrorStatusCode();
          final specificError = faker.lorem.sentence();

          // Mock the HTTP response with error
          dioAdapter.onGet(
            '$serverUrl/api/v1/query',
            (server) => server.reply(
              statusCode,
              {
                'status': 'error',
                'errorType': 'bad_data',
                'error': specificError,
              },
            ),
          );

          // Execute query
          final result = await apiClient.query(serverUrl, promQL);

          // Property: Error message should be descriptive
          result.fold(
            (failure) {
              // Message should not be empty
              expect(
                failure.message,
                isNotEmpty,
                reason: 'Iteration $i: Error message should not be empty',
              );

              // Message should contain useful information
              expect(
                failure.message.length,
                greaterThan(10),
                reason: 'Iteration $i: Error message should be descriptive (>10 chars)',
              );

              // For Prometheus errors, message should contain the error text
              if (statusCode == 200 || (statusCode >= 400 && statusCode < 500)) {
                expect(
                  failure.message.toLowerCase(),
                  anyOf(
                    contains('error'),
                    contains(specificError.toLowerCase()),
                  ),
                  reason: 'Iteration $i: Error message should contain error information',
                );
              }
            },
            (_) => fail('Should not be Right'),
          );

          // Reset adapter for next iteration
          dioAdapter = DioAdapter(dio: dio);
        }
      },
    );

    test(
      'for any error, the Failure should preserve original error information',
      () async {
        // Run property test 100 times verifying original error is preserved
        for (int i = 0; i < 100; i++) {
          final serverUrl = generateRandomServerUrl();
          final promQL = generateRandomPromQL();

          // Mock connection error (which has originalError)
          dioAdapter.onGet(
            '$serverUrl/api/v1/query',
            (server) => server.throws(
              0,
              DioException.connectionError(
                reason: 'Connection refused',
                requestOptions: RequestOptions(path: '$serverUrl/api/v1/query'),
              ),
            ),
          );

          // Execute query
          final result = await apiClient.query(serverUrl, promQL);

          // Property: Original error should be preserved
          result.fold(
            (failure) {
              // For network errors, originalError should be present
              if (failure is NetworkFailure) {
                expect(
                  failure.originalError,
                  isNotNull,
                  reason: 'Iteration $i: NetworkFailure should preserve originalError',
                );

                expect(
                  failure.originalError,
                  isA<DioException>(),
                  reason: 'Iteration $i: originalError should be DioException',
                );
              }
            },
            (_) => fail('Should not be Right'),
          );

          // Reset adapter for next iteration
          dioAdapter = DioAdapter(dio: dio);
        }
      },
    );

    test(
      'for any combination of server URL and error type, '
      'error handling should be consistent and predictable',
      () async {
        // Run property test 100 times with various combinations
        for (int i = 0; i < 100; i++) {
          final serverUrl = generateRandomServerUrl();
          final promQL = generateRandomPromQL();

          // Generate consistent error
          final statusCode = 500;
          final errorMessage = 'Internal server error';

          // Mock the same error twice
          dioAdapter.onGet(
            '$serverUrl/api/v1/query',
            (server) => server.reply(
              statusCode,
              {
                'status': 'error',
                'errorType': 'internal',
                'error': errorMessage,
              },
            ),
          );

          // Execute query twice
          final result1 = await apiClient.query(serverUrl, promQL);

          // Reset and mock again
          dioAdapter = DioAdapter(dio: dio);
          dioAdapter.onGet(
            '$serverUrl/api/v1/query',
            (server) => server.reply(
              statusCode,
              {
                'status': 'error',
                'errorType': 'internal',
                'error': errorMessage,
              },
            ),
          );

          final result2 = await apiClient.query(serverUrl, promQL);

          // Property: Same error should produce same type of Failure
          result1.fold(
            (failure1) {
              result2.fold(
                (failure2) {
                  expect(
                    failure1.runtimeType,
                    equals(failure2.runtimeType),
                    reason: 'Iteration $i: Same error should produce same Failure type',
                  );

                  expect(
                    failure1.message,
                    equals(failure2.message),
                    reason: 'Iteration $i: Same error should produce same message',
                  );

                  expect(
                    failure1.code,
                    equals(failure2.code),
                    reason: 'Iteration $i: Same error should produce same code',
                  );
                },
                (_) => fail('Second result should also be Left'),
              );
            },
            (_) => fail('First result should be Left'),
          );

          // Reset adapter for next iteration
          dioAdapter = DioAdapter(dio: dio);
        }
      },
    );
  });
}
