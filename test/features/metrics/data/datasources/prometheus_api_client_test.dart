import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/datasources/prometheus_api_client.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/models/prometheus_response.dart';

@GenerateMocks([Dio])
import 'prometheus_api_client_test.mocks.dart';

void main() {
  late PrometheusApiClient apiClient;
  late MockDio mockDio;

  setUp(() {
    mockDio = MockDio();
    apiClient = PrometheusApiClient(dio: mockDio);
  });

  group('PrometheusApiClient - query', () {
    const serverUrl = 'http://localhost:9090';
    const promQL = 'up';

    test('should perform successful instant query', () async {
      // Arrange
      final responseData = {
        'status': 'success',
        'data': {
          'resultType': 'vector',
          'result': [
            {
              'metric': {'__name__': 'up', 'instance': 'localhost:9090'},
              'value': [1234567890, '1']
            }
          ]
        }
      };

      when(mockDio.get(
        any,
        queryParameters: anyNamed('queryParameters'),
      )).thenAnswer((_) async => Response(
            data: responseData,
            statusCode: 200,
            requestOptions: RequestOptions(path: ''),
          ));

      // Act
      final result = await apiClient.query(serverUrl, promQL);

      // Assert
      expect(result.isRight(), true);
      result.fold(
        (failure) => fail('Should not return failure'),
        (response) {
          expect(response.status, 'success');
          expect(response.data?.resultType, 'vector');
          expect(response.data?.result.length, 1);
          expect(response.data?.result[0].metric['__name__'], 'up');
        },
      );

      verify(mockDio.get(
        'http://localhost:9090/api/v1/query',
        queryParameters: {'query': promQL},
      )).called(1);
    });

    test('should handle query with custom time parameter', () async {
      // Arrange
      final time = DateTime(2024, 1, 1);
      final responseData = {
        'status': 'success',
        'data': {
          'resultType': 'vector',
          'result': []
        }
      };

      when(mockDio.get(
        any,
        queryParameters: anyNamed('queryParameters'),
      )).thenAnswer((_) async => Response(
            data: responseData,
            statusCode: 200,
            requestOptions: RequestOptions(path: ''),
          ));

      // Act
      await apiClient.query(serverUrl, promQL, time: time);

      // Assert
      verify(mockDio.get(
        'http://localhost:9090/api/v1/query',
        queryParameters: {
          'query': promQL,
          'time': time.millisecondsSinceEpoch / 1000,
        },
      )).called(1);
    });

    test('should handle Prometheus error response', () async {
      // Arrange
      final responseData = {
        'status': 'error',
        'errorType': 'bad_data',
        'error': 'invalid PromQL query'
      };

      when(mockDio.get(
        any,
        queryParameters: anyNamed('queryParameters'),
      )).thenAnswer((_) async => Response(
            data: responseData,
            statusCode: 200,
            requestOptions: RequestOptions(path: ''),
          ));

      // Act
      final result = await apiClient.query(serverUrl, promQL);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<ServerFailure>());
          expect(failure.message, contains('invalid PromQL query'));
        },
        (_) => fail('Should return failure'),
      );
    });

    test('should handle connection timeout', () async {
      // Arrange
      when(mockDio.get(
        any,
        queryParameters: anyNamed('queryParameters'),
      )).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: ''),
          type: DioExceptionType.connectionTimeout,
          message: 'Connection timeout',
        ),
      );

      // Act
      final result = await apiClient.query(serverUrl, promQL);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<NetworkFailure>());
          expect(failure.message, contains('timeout'));
          expect(failure.code, 'TIMEOUT');
        },
        (_) => fail('Should return failure'),
      );
    });

    test('should handle connection error', () async {
      // Arrange
      when(mockDio.get(
        any,
        queryParameters: anyNamed('queryParameters'),
      )).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: ''),
          type: DioExceptionType.connectionError,
          message: 'Connection refused',
        ),
      );

      // Act
      final result = await apiClient.query(serverUrl, promQL);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<NetworkFailure>());
          expect(failure.message, contains('Unable to reach server'));
          expect(failure.code, 'CONNECTION_ERROR');
        },
        (_) => fail('Should return failure'),
      );
    });

    test('should handle 4xx client errors', () async {
      // Arrange
      when(mockDio.get(
        any,
        queryParameters: anyNamed('queryParameters'),
      )).thenAnswer((_) async => Response(
            data: {'error': 'Bad request'},
            statusCode: 400,
            requestOptions: RequestOptions(path: ''),
          ));

      // Act
      final result = await apiClient.query(serverUrl, promQL);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<ServerFailure>());
          expect(failure.code, '400');
        },
        (_) => fail('Should return failure'),
      );
    });

    test('should handle parsing errors', () async {
      // Arrange
      when(mockDio.get(
        any,
        queryParameters: anyNamed('queryParameters'),
      )).thenAnswer((_) async => Response(
            data: 'invalid json',
            statusCode: 200,
            requestOptions: RequestOptions(path: ''),
          ));

      // Act
      final result = await apiClient.query(serverUrl, promQL);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<ParsingFailure>());
          expect(failure.message, contains('Failed to parse'));
        },
        (_) => fail('Should return failure'),
      );
    });
  });

  group('PrometheusApiClient - queryRange', () {
    const serverUrl = 'http://localhost:9090';
    const promQL = 'up';
    final start = DateTime(2024, 1, 1, 0, 0);
    final end = DateTime(2024, 1, 1, 1, 0);
    const step = '15s';

    test('should perform successful range query', () async {
      // Arrange
      final responseData = {
        'status': 'success',
        'data': {
          'resultType': 'matrix',
          'result': [
            {
              'metric': {'__name__': 'up', 'instance': 'localhost:9090'},
              'values': [
                [1234567890, '1'],
                [1234567905, '1'],
              ]
            }
          ]
        }
      };

      when(mockDio.get(
        any,
        queryParameters: anyNamed('queryParameters'),
      )).thenAnswer((_) async => Response(
            data: responseData,
            statusCode: 200,
            requestOptions: RequestOptions(path: ''),
          ));

      // Act
      final result = await apiClient.queryRange(
        serverUrl,
        promQL,
        start: start,
        end: end,
        step: step,
      );

      // Assert
      expect(result.isRight(), true);
      result.fold(
        (failure) => fail('Should not return failure'),
        (response) {
          expect(response.status, 'success');
          expect(response.data?.resultType, 'matrix');
          expect(response.data?.result[0].values?.length, 2);
        },
      );

      verify(mockDio.get(
        'http://localhost:9090/api/v1/query_range',
        queryParameters: {
          'query': promQL,
          'start': start.millisecondsSinceEpoch / 1000,
          'end': end.millisecondsSinceEpoch / 1000,
          'step': step,
        },
      )).called(1);
    });

    test('should handle range query timeout', () async {
      // Arrange
      when(mockDio.get(
        any,
        queryParameters: anyNamed('queryParameters'),
      )).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: ''),
          type: DioExceptionType.receiveTimeout,
          message: 'Receive timeout',
        ),
      );

      // Act
      final result = await apiClient.queryRange(
        serverUrl,
        promQL,
        start: start,
        end: end,
        step: step,
      );

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<NetworkFailure>());
          expect(failure.code, 'TIMEOUT');
        },
        (_) => fail('Should return failure'),
      );
    });
  });

  group('PrometheusApiClient - checkHealth', () {
    const serverUrl = 'http://localhost:9090';

    test('should return true for healthy server', () async {
      // Arrange
      when(mockDio.get(any)).thenAnswer((_) async => Response(
            data: 'Prometheus is Healthy.',
            statusCode: 200,
            requestOptions: RequestOptions(path: ''),
          ));

      // Act
      final result = await apiClient.checkHealth(serverUrl);

      // Assert
      expect(result.isRight(), true);
      result.fold(
        (failure) => fail('Should not return failure'),
        (isHealthy) => expect(isHealthy, true),
      );

      verify(mockDio.get('http://localhost:9090/-/healthy')).called(1);
    });

    test('should handle unhealthy server', () async {
      // Arrange
      when(mockDio.get(any)).thenAnswer((_) async => Response(
            data: 'Unhealthy',
            statusCode: 503,
            requestOptions: RequestOptions(path: ''),
          ));

      // Act
      final result = await apiClient.checkHealth(serverUrl);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<ServerFailure>());
          expect(failure.message, contains('unhealthy'));
        },
        (_) => fail('Should return failure'),
      );
    });

    test('should handle connection error during health check', () async {
      // Arrange
      when(mockDio.get(any)).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: ''),
          type: DioExceptionType.connectionError,
        ),
      );

      // Act
      final result = await apiClient.checkHealth(serverUrl);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<NetworkFailure>());
          expect(failure.code, 'CONNECTION_ERROR');
        },
        (_) => fail('Should return failure'),
      );
    });
  });

  group('PrometheusApiClient - getTargets', () {
    const serverUrl = 'http://localhost:9090';

    test('should successfully get list of targets', () async {
      // Arrange
      final responseData = {
        'status': 'success',
        'data': {
          'activeTargets': [
            {
              'discoveredLabels': {
                '__address__': 'localhost:9100',
                '__metrics_path__': '/metrics',
                '__scheme__': 'http',
                'job': 'node_exporter',
              },
              'labels': {
                'instance': 'localhost:9100',
                'job': 'node_exporter',
              },
              'scrapePool': 'node_exporter',
              'scrapeUrl': 'http://localhost:9100/metrics',
              'globalUrl': 'http://localhost:9100/metrics',
              'lastError': '',
              'lastScrape': '2024-01-01T12:00:00.000Z',
              'lastScrapeDuration': 0.123,
              'health': 'up',
            },
            {
              'discoveredLabels': {
                '__address__': 'localhost:9101',
                '__metrics_path__': '/metrics',
                '__scheme__': 'http',
                'job': 'node_exporter',
              },
              'labels': {
                'instance': 'localhost:9101',
                'job': 'node_exporter',
              },
              'scrapePool': 'node_exporter',
              'scrapeUrl': 'http://localhost:9101/metrics',
              'globalUrl': 'http://localhost:9101/metrics',
              'lastError': '',
              'lastScrape': '2024-01-01T12:00:00.000Z',
              'lastScrapeDuration': 0.456,
              'health': 'up',
            },
          ],
          'droppedTargets': [],
        },
      };

      when(mockDio.get(any)).thenAnswer((_) async => Response(
            data: responseData,
            statusCode: 200,
            requestOptions: RequestOptions(path: ''),
          ));

      // Act
      final result = await apiClient.getTargets(serverUrl);

      // Assert
      expect(result.isRight(), true);
      result.fold(
        (failure) => fail('Should not return failure'),
        (targets) {
          expect(targets.length, 2);
          expect(targets[0]['labels']['instance'], 'localhost:9100');
          expect(targets[0]['health'], 'up');
          expect(targets[1]['labels']['instance'], 'localhost:9101');
          expect(targets[1]['health'], 'up');
        },
      );

      verify(mockDio.get('http://localhost:9090/api/v1/targets')).called(1);
    });

    test('should handle empty targets list', () async {
      // Arrange
      final responseData = {
        'status': 'success',
        'data': {
          'activeTargets': [],
          'droppedTargets': [],
        },
      };

      when(mockDio.get(any)).thenAnswer((_) async => Response(
            data: responseData,
            statusCode: 200,
            requestOptions: RequestOptions(path: ''),
          ));

      // Act
      final result = await apiClient.getTargets(serverUrl);

      // Assert
      expect(result.isRight(), true);
      result.fold(
        (failure) => fail('Should not return failure'),
        (targets) {
          expect(targets.length, 0);
        },
      );
    });

    test('should handle missing activeTargets field', () async {
      // Arrange
      final responseData = {
        'status': 'success',
        'data': {
          'droppedTargets': [],
        },
      };

      when(mockDio.get(any)).thenAnswer((_) async => Response(
            data: responseData,
            statusCode: 200,
            requestOptions: RequestOptions(path: ''),
          ));

      // Act
      final result = await apiClient.getTargets(serverUrl);

      // Assert
      expect(result.isRight(), true);
      result.fold(
        (failure) => fail('Should not return failure'),
        (targets) {
          expect(targets.length, 0);
        },
      );
    });

    test('should handle Prometheus error response', () async {
      // Arrange
      final responseData = {
        'status': 'error',
        'errorType': 'internal',
        'error': 'Failed to retrieve targets',
      };

      when(mockDio.get(any)).thenAnswer((_) async => Response(
            data: responseData,
            statusCode: 200,
            requestOptions: RequestOptions(path: ''),
          ));

      // Act
      final result = await apiClient.getTargets(serverUrl);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<ServerFailure>());
          expect(failure.message, contains('Failed to retrieve targets'));
          expect(failure.code, 'internal');
        },
        (_) => fail('Should return failure'),
      );
    });

    test('should handle 4xx client errors', () async {
      // Arrange
      when(mockDio.get(any)).thenAnswer((_) async => Response(
            data: {'error': 'Bad request'},
            statusCode: 400,
            requestOptions: RequestOptions(path: ''),
          ));

      // Act
      final result = await apiClient.getTargets(serverUrl);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<ServerFailure>());
          expect(failure.code, '400');
        },
        (_) => fail('Should return failure'),
      );
    });

    test('should handle 5xx server errors', () async {
      // Arrange
      when(mockDio.get(any)).thenAnswer((_) async => Response(
            data: 'Internal Server Error',
            statusCode: 500,
            requestOptions: RequestOptions(path: ''),
          ));

      // Act
      final result = await apiClient.getTargets(serverUrl);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<ServerFailure>());
          expect(failure.code, '500');
        },
        (_) => fail('Should return failure'),
      );
    });

    test('should handle connection timeout', () async {
      // Arrange
      when(mockDio.get(any)).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: ''),
          type: DioExceptionType.connectionTimeout,
          message: 'Connection timeout',
        ),
      );

      // Act
      final result = await apiClient.getTargets(serverUrl);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<NetworkFailure>());
          expect(failure.message, contains('timeout'));
          expect(failure.code, 'TIMEOUT');
        },
        (_) => fail('Should return failure'),
      );
    });

    test('should handle connection error', () async {
      // Arrange
      when(mockDio.get(any)).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: ''),
          type: DioExceptionType.connectionError,
          message: 'Connection refused',
        ),
      );

      // Act
      final result = await apiClient.getTargets(serverUrl);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<NetworkFailure>());
          expect(failure.message, contains('Unable to reach server'));
          expect(failure.code, 'CONNECTION_ERROR');
        },
        (_) => fail('Should return failure'),
      );
    });

    test('should handle parsing errors', () async {
      // Arrange
      when(mockDio.get(any)).thenAnswer((_) async => Response(
            data: 'invalid json',
            statusCode: 200,
            requestOptions: RequestOptions(path: ''),
          ));

      // Act
      final result = await apiClient.getTargets(serverUrl);

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<ParsingFailure>());
          expect(failure.message, contains('Failed to parse targets response'));
        },
        (_) => fail('Should return failure'),
      );
    });

    test('should extract target information correctly', () async {
      // Arrange
      final responseData = {
        'status': 'success',
        'data': {
          'activeTargets': [
            {
              'discoveredLabels': {
                '__address__': '192.168.1.100:9100',
                'job': 'node',
              },
              'labels': {
                'instance': '192.168.1.100:9100',
                'job': 'node',
                'env': 'production',
                'datacenter': 'dc1',
              },
              'scrapePool': 'node',
              'scrapeUrl': 'http://192.168.1.100:9100/metrics',
              'health': 'up',
              'lastError': '',
            },
          ],
        },
      };

      when(mockDio.get(any)).thenAnswer((_) async => Response(
            data: responseData,
            statusCode: 200,
            requestOptions: RequestOptions(path: ''),
          ));

      // Act
      final result = await apiClient.getTargets(serverUrl);

      // Assert
      expect(result.isRight(), true);
      result.fold(
        (failure) => fail('Should not return failure'),
        (targets) {
          expect(targets.length, 1);
          final target = targets[0];
          
          // Check labels
          expect(target['labels'], isA<Map>());
          final labels = target['labels'] as Map<String, dynamic>;
          expect(labels['instance'], '192.168.1.100:9100');
          expect(labels['job'], 'node');
          expect(labels['env'], 'production');
          expect(labels['datacenter'], 'dc1');
          
          // Check other fields
          expect(target['health'], 'up');
          expect(target['scrapeUrl'], 'http://192.168.1.100:9100/metrics');
          expect(target['scrapePool'], 'node');
        },
      );
    });
  });

  group('PrometheusApiClient - URL building', () {
    test('should handle server URL with trailing slash', () async {
      // Arrange
      const serverUrl = 'http://localhost:9090/';
      final responseData = {
        'status': 'success',
        'data': {'resultType': 'vector', 'result': []}
      };

      when(mockDio.get(
        any,
        queryParameters: anyNamed('queryParameters'),
      )).thenAnswer((_) async => Response(
            data: responseData,
            statusCode: 200,
            requestOptions: RequestOptions(path: ''),
          ));

      // Act
      await apiClient.query(serverUrl, 'up');

      // Assert
      verify(mockDio.get(
        'http://localhost:9090/api/v1/query',
        queryParameters: anyNamed('queryParameters'),
      )).called(1);
    });

    test('should handle server URL without trailing slash', () async {
      // Arrange
      const serverUrl = 'http://localhost:9090';
      final responseData = {
        'status': 'success',
        'data': {'resultType': 'vector', 'result': []}
      };

      when(mockDio.get(
        any,
        queryParameters: anyNamed('queryParameters'),
      )).thenAnswer((_) async => Response(
            data: responseData,
            statusCode: 200,
            requestOptions: RequestOptions(path: ''),
          ));

      // Act
      await apiClient.query(serverUrl, 'up');

      // Assert
      verify(mockDio.get(
        'http://localhost:9090/api/v1/query',
        queryParameters: anyNamed('queryParameters'),
      )).called(1);
    });
  });

  group('PrometheusApiClient - DioException handling', () {
    const serverUrl = 'http://localhost:9090';

    test('should handle cancelled request', () async {
      // Arrange
      when(mockDio.get(
        any,
        queryParameters: anyNamed('queryParameters'),
      )).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: ''),
          type: DioExceptionType.cancel,
        ),
      );

      // Act
      final result = await apiClient.query(serverUrl, 'up');

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<NetworkFailure>());
          expect(failure.code, 'CANCELLED');
        },
        (_) => fail('Should return failure'),
      );
    });

    test('should handle bad certificate', () async {
      // Arrange
      when(mockDio.get(
        any,
        queryParameters: anyNamed('queryParameters'),
      )).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: ''),
          type: DioExceptionType.badCertificate,
        ),
      );

      // Act
      final result = await apiClient.query(serverUrl, 'up');

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<NetworkFailure>());
          expect(failure.code, 'BAD_CERTIFICATE');
        },
        (_) => fail('Should return failure'),
      );
    });

    test('should handle 5xx server errors', () async {
      // Arrange
      when(mockDio.get(
        any,
        queryParameters: anyNamed('queryParameters'),
      )).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: ''),
          type: DioExceptionType.badResponse,
          response: Response(
            statusCode: 500,
            data: 'Internal Server Error',
            requestOptions: RequestOptions(path: ''),
          ),
        ),
      );

      // Act
      final result = await apiClient.query(serverUrl, 'up');

      // Assert
      expect(result.isLeft(), true);
      result.fold(
        (failure) {
          expect(failure, isA<ServerFailure>());
          expect(failure.code, '500');
          expect(failure.message, contains('Server error'));
        },
        (_) => fail('Should return failure'),
      );
    });
  });
}
