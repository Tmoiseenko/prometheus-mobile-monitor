import 'package:flutter_test/flutter_test.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/models/prometheus_response.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/models/prometheus_data.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/models/prometheus_result.dart';

void main() {
  group('PrometheusResponse', () {
    test('should parse successful instant query response', () {
      // Arrange
      final json = {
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

      // Act
      final response = PrometheusResponse.fromJson(json);

      // Assert
      expect(response.status, 'success');
      expect(response.isSuccess, true);
      expect(response.data, isNotNull);
      expect(response.data!.resultType, 'vector');
      expect(response.data!.result.length, 1);
      expect(response.errorType, isNull);
      expect(response.error, isNull);
    });

    test('should parse error response', () {
      // Arrange
      final json = {
        'status': 'error',
        'errorType': 'bad_data',
        'error': 'invalid PromQL expression'
      };

      // Act
      final response = PrometheusResponse.fromJson(json);

      // Assert
      expect(response.status, 'error');
      expect(response.isSuccess, false);
      expect(response.data, isNull);
      expect(response.errorType, 'bad_data');
      expect(response.error, 'invalid PromQL expression');
    });

    test('should serialize to JSON correctly', () {
      // Arrange
      final response = PrometheusResponse(
        status: 'success',
        data: PrometheusData(
          resultType: 'vector',
          result: [
            PrometheusResult(
              metric: {'__name__': 'up'},
              value: [1234567890, '1'],
            )
          ],
        ),
      );

      // Act
      final json = response.toJson();

      // Assert
      expect(json['status'], 'success');
      expect(json['data'], isNotNull);
      expect(json['data']['resultType'], 'vector');
      expect(json['data']['result'], isA<List>());
    });
  });

  group('PrometheusData', () {
    test('should parse data with multiple results', () {
      // Arrange
      final json = {
        'resultType': 'vector',
        'result': [
          {
            'metric': {'instance': 'host1'},
            'value': [1234567890, '1']
          },
          {
            'metric': {'instance': 'host2'},
            'value': [1234567890, '0']
          }
        ]
      };

      // Act
      final data = PrometheusData.fromJson(json);

      // Assert
      expect(data.resultType, 'vector');
      expect(data.result.length, 2);
      expect(data.result[0].metric['instance'], 'host1');
      expect(data.result[1].metric['instance'], 'host2');
    });

    test('should parse matrix result type', () {
      // Arrange
      final json = {
        'resultType': 'matrix',
        'result': [
          {
            'metric': {'instance': 'host1'},
            'values': [
              [1234567890, '1'],
              [1234567905, '1']
            ]
          }
        ]
      };

      // Act
      final data = PrometheusData.fromJson(json);

      // Assert
      expect(data.resultType, 'matrix');
      expect(data.result.length, 1);
      expect(data.result[0].values, isNotNull);
      expect(data.result[0].values!.length, 2);
    });

    test('should serialize to JSON correctly', () {
      // Arrange
      final data = PrometheusData(
        resultType: 'vector',
        result: [
          PrometheusResult(
            metric: {'instance': 'host1'},
            value: [1234567890, '1'],
          )
        ],
      );

      // Act
      final json = data.toJson();

      // Assert
      expect(json['resultType'], 'vector');
      expect(json['result'], isA<List>());
      expect(json['result'].length, 1);
    });
  });

  group('PrometheusResult', () {
    test('should parse instant query result', () {
      // Arrange
      final json = {
        'metric': {
          '__name__': 'up',
          'instance': 'localhost:9090',
          'job': 'prometheus'
        },
        'value': [1234567890, '1']
      };

      // Act
      final result = PrometheusResult.fromJson(json);

      // Assert
      expect(result.metric['__name__'], 'up');
      expect(result.metric['instance'], 'localhost:9090');
      expect(result.metric['job'], 'prometheus');
      expect(result.value, isNotNull);
      expect(result.value!.length, 2);
      expect(result.values, isNull);
    });

    test('should parse range query result', () {
      // Arrange
      final json = {
        'metric': {'instance': 'localhost:9090'},
        'values': [
          [1234567890, '1'],
          [1234567905, '0.95'],
          [1234567920, '1']
        ]
      };

      // Act
      final result = PrometheusResult.fromJson(json);

      // Assert
      expect(result.metric['instance'], 'localhost:9090');
      expect(result.value, isNull);
      expect(result.values, isNotNull);
      expect(result.values!.length, 3);
    });

    test('should extract instant value as double from string', () {
      // Arrange
      final result = PrometheusResult(
        metric: {'instance': 'host1'},
        value: [1234567890, '42.5'],
      );

      // Act
      final value = result.instantValue;

      // Assert
      expect(value, 42.5);
    });

    test('should extract instant value as double from number', () {
      // Arrange
      final result = PrometheusResult(
        metric: {'instance': 'host1'},
        value: [1234567890, 42.5],
      );

      // Act
      final value = result.instantValue;

      // Assert
      expect(value, 42.5);
    });

    test('should return null for invalid instant value', () {
      // Arrange
      final result = PrometheusResult(
        metric: {'instance': 'host1'},
        value: [1234567890, 'invalid'],
      );

      // Act
      final value = result.instantValue;

      // Assert
      expect(value, isNull);
    });

    test('should extract instant timestamp', () {
      // Arrange
      final result = PrometheusResult(
        metric: {'instance': 'host1'},
        value: [1234567890, '1'],
      );

      // Act
      final timestamp = result.instantTimestamp;

      // Assert
      expect(timestamp, isNotNull);
      expect(timestamp!.millisecondsSinceEpoch, 1234567890000);
    });

    test('should return null for missing timestamp', () {
      // Arrange
      final result = PrometheusResult(
        metric: {'instance': 'host1'},
        value: null,
      );

      // Act
      final timestamp = result.instantTimestamp;

      // Assert
      expect(timestamp, isNull);
    });

    test('should serialize to JSON correctly', () {
      // Arrange
      final result = PrometheusResult(
        metric: {'instance': 'host1'},
        value: [1234567890, '1'],
      );

      // Act
      final json = result.toJson();

      // Assert
      expect(json['metric'], isA<Map>());
      expect(json['metric']['instance'], 'host1');
      expect(json['value'], isA<List>());
      expect(json['value'].length, 2);
    });

    test('should handle numeric metric values', () {
      // Arrange
      final json = {
        'metric': {
          '__name__': 'test',
          'port': 9090, // numeric value
        },
        'value': [1234567890, '1']
      };

      // Act
      final result = PrometheusResult.fromJson(json);

      // Assert
      expect(result.metric['port'], '9090'); // Should be converted to string
    });
  });

  group('PrometheusResponse - Edge Cases', () {
    test('should handle empty result array', () {
      // Arrange
      final json = {
        'status': 'success',
        'data': {'resultType': 'vector', 'result': []}
      };

      // Act
      final response = PrometheusResponse.fromJson(json);

      // Assert
      expect(response.isSuccess, true);
      expect(response.data!.result, isEmpty);
    });

    test('should handle response without data field', () {
      // Arrange
      final json = {
        'status': 'error',
        'errorType': 'timeout',
        'error': 'query timeout'
      };

      // Act
      final response = PrometheusResponse.fromJson(json);

      // Assert
      expect(response.isSuccess, false);
      expect(response.data, isNull);
    });

    test('should handle result with empty metric labels', () {
      // Arrange
      final json = {
        'metric': {},
        'value': [1234567890, '1']
      };

      // Act
      final result = PrometheusResult.fromJson(json);

      // Assert
      expect(result.metric, isEmpty);
      expect(result.value, isNotNull);
    });
  });
}
