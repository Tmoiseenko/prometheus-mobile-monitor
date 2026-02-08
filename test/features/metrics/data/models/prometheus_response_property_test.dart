import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:faker/faker.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/models/prometheus_response.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/models/prometheus_result.dart';

void main() {
  group('Property Test: Prometheus Response Parsing (Round-trip)', () {
    final faker = Faker();
    final random = Random();

    /// Helper function to generate random metric labels
    Map<String, String> generateRandomMetricLabels() {
      final labelCount = random.nextInt(5) + 1; // 1-5 labels
      final labels = <String, String>{};
      
      final possibleLabelNames = [
        '__name__',
        'instance',
        'job',
        'mode',
        'mountpoint',
        'device',
        'cpu',
        'handler',
        'code',
      ];
      
      for (int i = 0; i < labelCount; i++) {
        final labelName = possibleLabelNames[random.nextInt(possibleLabelNames.length)];
        final labelValue = faker.randomGenerator.boolean()
            ? faker.internet.ipv4Address() + ':' + faker.randomGenerator.integer(65535, min: 1024).toString()
            : faker.lorem.word();
        labels[labelName] = labelValue;
      }
      
      return labels;
    }

    /// Helper function to generate random timestamp
    int generateRandomTimestamp() {
      // Generate timestamp in seconds (Prometheus format)
      return faker.date.dateTime(minYear: 2020, maxYear: 2024).millisecondsSinceEpoch ~/ 1000;
    }

    /// Helper function to generate random metric value
    String generateRandomMetricValue() {
      // Prometheus returns values as strings
      final value = random.nextDouble() * 100;
      return value.toStringAsFixed(random.nextInt(5)); // 0-4 decimal places
    }

    /// Helper function to generate instant query result JSON
    Map<String, dynamic> generateInstantQueryJson() {
      final resultCount = random.nextInt(5) + 1; // 1-5 results
      final results = <Map<String, dynamic>>[];
      
      for (int i = 0; i < resultCount; i++) {
        results.add({
          'metric': generateRandomMetricLabels(),
          'value': [
            generateRandomTimestamp(),
            generateRandomMetricValue(),
          ],
        });
      }
      
      return {
        'status': 'success',
        'data': {
          'resultType': 'vector',
          'result': results,
        },
      };
    }

    /// Helper function to generate range query result JSON
    Map<String, dynamic> generateRangeQueryJson() {
      final resultCount = random.nextInt(3) + 1; // 1-3 results
      final results = <Map<String, dynamic>>[];
      
      for (int i = 0; i < resultCount; i++) {
        final valueCount = random.nextInt(10) + 5; // 5-14 values
        final values = <List<dynamic>>[];
        
        int baseTimestamp = generateRandomTimestamp();
        for (int j = 0; j < valueCount; j++) {
          values.add([
            baseTimestamp + (j * 15), // 15 second intervals
            generateRandomMetricValue(),
          ]);
        }
        
        results.add({
          'metric': generateRandomMetricLabels(),
          'values': values,
        });
      }
      
      return {
        'status': 'success',
        'data': {
          'resultType': 'matrix',
          'result': results,
        },
      };
    }

    /// Helper function to generate error response JSON
    Map<String, dynamic> generateErrorResponseJson() {
      final errorTypes = ['bad_data', 'timeout', 'canceled', 'exec_error', 'internal'];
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

    /// Helper function to verify metric labels are preserved
    void verifyMetricLabels(
      Map<String, String> original,
      Map<String, String> parsed,
      String context,
    ) {
      expect(
        parsed.length,
        equals(original.length),
        reason: '$context: Metric label count should be preserved',
      );
      
      for (final entry in original.entries) {
        expect(
          parsed.containsKey(entry.key),
          isTrue,
          reason: '$context: Metric label "${entry.key}" should be present',
        );
        expect(
          parsed[entry.key],
          equals(entry.value),
          reason: '$context: Metric label "${entry.key}" value should match',
        );
      }
    }

    /// Helper function to verify instant value is preserved
    void verifyInstantValue(
      List<dynamic> original,
      List<dynamic>? parsed,
      String context,
    ) {
      expect(
        parsed,
        isNotNull,
        reason: '$context: Instant value should not be null',
      );
      
      expect(
        parsed!.length,
        equals(2),
        reason: '$context: Instant value should have 2 elements [timestamp, value]',
      );
      
      // Verify timestamp
      expect(
        parsed[0],
        equals(original[0]),
        reason: '$context: Timestamp should be preserved',
      );
      
      // Verify value (as string)
      expect(
        parsed[1],
        equals(original[1]),
        reason: '$context: Value should be preserved',
      );
    }

    /// Helper function to verify range values are preserved
    void verifyRangeValues(
      List<List<dynamic>> original,
      List<List<dynamic>>? parsed,
      String context,
    ) {
      expect(
        parsed,
        isNotNull,
        reason: '$context: Range values should not be null',
      );
      
      expect(
        parsed!.length,
        equals(original.length),
        reason: '$context: Range values count should be preserved',
      );
      
      for (int i = 0; i < original.length; i++) {
        expect(
          parsed[i].length,
          equals(2),
          reason: '$context: Each value should have 2 elements [timestamp, value]',
        );
        
        expect(
          parsed[i][0],
          equals(original[i][0]),
          reason: '$context: Timestamp at index $i should be preserved',
        );
        
        expect(
          parsed[i][1],
          equals(original[i][1]),
          reason: '$context: Value at index $i should be preserved',
        );
      }
    }

    // Feature: prometheus-mobile-monitor, Property 18: Парсинг ответов Prometheus
    // **Validates: Requirements 8.3**
    test(
      'for any valid instant query JSON response from Prometheus API, '
      'parsing should successfully extract metric values, '
      'and these values should match the original data in JSON (round-trip)',
      () async {
        // Run property test 100 times with different instant query responses
        for (int i = 0; i < 100; i++) {
          // Generate random instant query JSON
          final json = generateInstantQueryJson();
          
          // Parse the JSON
          final response = PrometheusResponse.fromJson(json);
          
          // Property 1: Status should be preserved
          expect(
            response.status,
            equals('success'),
            reason: 'Iteration $i: Status should be "success"',
          );
          
          expect(
            response.isSuccess,
            isTrue,
            reason: 'Iteration $i: isSuccess should be true',
          );
          
          // Property 2: Data should not be null
          expect(
            response.data,
            isNotNull,
            reason: 'Iteration $i: Data should not be null for success response',
          );
          
          // Property 3: Result type should be preserved
          final originalResultType = json['data']['resultType'] as String;
          expect(
            response.data!.resultType,
            equals(originalResultType),
            reason: 'Iteration $i: Result type should be preserved',
          );
          
          // Property 4: Result count should be preserved
          final originalResults = json['data']['result'] as List<dynamic>;
          expect(
            response.data!.result.length,
            equals(originalResults.length),
            reason: 'Iteration $i: Result count should be preserved',
          );
          
          // Property 5: Each result should preserve metric labels and values
          for (int j = 0; j < originalResults.length; j++) {
            final originalResult = originalResults[j] as Map<String, dynamic>;
            final parsedResult = response.data!.result[j];
            
            // Verify metric labels
            final originalMetric = originalResult['metric'] as Map<String, dynamic>;
            final originalMetricStrings = originalMetric.map(
              (key, value) => MapEntry(key.toString(), value.toString()),
            );
            verifyMetricLabels(
              originalMetricStrings,
              parsedResult.metric,
              'Iteration $i, Result $j',
            );
            
            // Verify instant value
            final originalValue = originalResult['value'] as List<dynamic>;
            verifyInstantValue(
              originalValue,
              parsedResult.value,
              'Iteration $i, Result $j',
            );
            
            // Verify values field is null for instant queries
            expect(
              parsedResult.values,
              isNull,
              reason: 'Iteration $i, Result $j: values should be null for instant query',
            );
          }
          
          // Property 6: Round-trip - serialize back to JSON and verify
          final serialized = response.toJson();
          
          expect(
            serialized['status'],
            equals(json['status']),
            reason: 'Iteration $i: Round-trip status should match',
          );
          
          expect(
            serialized['data']['resultType'],
            equals(json['data']['resultType']),
            reason: 'Iteration $i: Round-trip resultType should match',
          );
          
          expect(
            serialized['data']['result'].length,
            equals(originalResults.length),
            reason: 'Iteration $i: Round-trip result count should match',
          );
        }
      },
    );

    // Property test for range queries
    test(
      'for any valid range query JSON response from Prometheus API, '
      'parsing should successfully extract time series values, '
      'and these values should match the original data in JSON (round-trip)',
      () async {
        // Run property test 100 times with different range query responses
        for (int i = 0; i < 100; i++) {
          // Generate random range query JSON
          final json = generateRangeQueryJson();
          
          // Parse the JSON
          final response = PrometheusResponse.fromJson(json);
          
          // Property 1: Status should be preserved
          expect(
            response.status,
            equals('success'),
            reason: 'Iteration $i: Status should be "success"',
          );
          
          expect(
            response.isSuccess,
            isTrue,
            reason: 'Iteration $i: isSuccess should be true',
          );
          
          // Property 2: Data should not be null
          expect(
            response.data,
            isNotNull,
            reason: 'Iteration $i: Data should not be null for success response',
          );
          
          // Property 3: Result type should be "matrix" for range queries
          expect(
            response.data!.resultType,
            equals('matrix'),
            reason: 'Iteration $i: Result type should be "matrix" for range query',
          );
          
          // Property 4: Result count should be preserved
          final originalResults = json['data']['result'] as List<dynamic>;
          expect(
            response.data!.result.length,
            equals(originalResults.length),
            reason: 'Iteration $i: Result count should be preserved',
          );
          
          // Property 5: Each result should preserve metric labels and time series values
          for (int j = 0; j < originalResults.length; j++) {
            final originalResult = originalResults[j] as Map<String, dynamic>;
            final parsedResult = response.data!.result[j];
            
            // Verify metric labels
            final originalMetric = originalResult['metric'] as Map<String, dynamic>;
            final originalMetricStrings = originalMetric.map(
              (key, value) => MapEntry(key.toString(), value.toString()),
            );
            verifyMetricLabels(
              originalMetricStrings,
              parsedResult.metric,
              'Iteration $i, Result $j',
            );
            
            // Verify range values
            final originalValues = (originalResult['values'] as List<dynamic>)
                .map((e) => e as List<dynamic>)
                .toList();
            verifyRangeValues(
              originalValues,
              parsedResult.values,
              'Iteration $i, Result $j',
            );
            
            // Verify value field is null for range queries
            expect(
              parsedResult.value,
              isNull,
              reason: 'Iteration $i, Result $j: value should be null for range query',
            );
          }
          
          // Property 6: Round-trip - serialize back to JSON and verify
          final serialized = response.toJson();
          
          expect(
            serialized['status'],
            equals(json['status']),
            reason: 'Iteration $i: Round-trip status should match',
          );
          
          expect(
            serialized['data']['resultType'],
            equals(json['data']['resultType']),
            reason: 'Iteration $i: Round-trip resultType should match',
          );
          
          expect(
            serialized['data']['result'].length,
            equals(originalResults.length),
            reason: 'Iteration $i: Round-trip result count should match',
          );
        }
      },
    );

    // Property test for error responses
    test(
      'for any error JSON response from Prometheus API, '
      'parsing should successfully extract error information, '
      'and these values should match the original data in JSON (round-trip)',
      () async {
        // Run property test 100 times with different error responses
        for (int i = 0; i < 100; i++) {
          // Generate random error response JSON
          final json = generateErrorResponseJson();
          
          // Parse the JSON
          final response = PrometheusResponse.fromJson(json);
          
          // Property 1: Status should be "error"
          expect(
            response.status,
            equals('error'),
            reason: 'Iteration $i: Status should be "error"',
          );
          
          expect(
            response.isSuccess,
            isFalse,
            reason: 'Iteration $i: isSuccess should be false for error response',
          );
          
          // Property 2: Data should be null for error responses
          expect(
            response.data,
            isNull,
            reason: 'Iteration $i: Data should be null for error response',
          );
          
          // Property 3: Error type should be preserved
          final originalErrorType = json['errorType'] as String;
          expect(
            response.errorType,
            equals(originalErrorType),
            reason: 'Iteration $i: Error type should be preserved',
          );
          
          // Property 4: Error message should be preserved
          final originalError = json['error'] as String;
          expect(
            response.error,
            equals(originalError),
            reason: 'Iteration $i: Error message should be preserved',
          );
          
          // Property 5: Round-trip - serialize back to JSON and verify
          final serialized = response.toJson();
          
          expect(
            serialized['status'],
            equals(json['status']),
            reason: 'Iteration $i: Round-trip status should match',
          );
          
          expect(
            serialized['errorType'],
            equals(json['errorType']),
            reason: 'Iteration $i: Round-trip errorType should match',
          );
          
          expect(
            serialized['error'],
            equals(json['error']),
            reason: 'Iteration $i: Round-trip error should match',
          );
          
          // Data should not be in serialized JSON for error responses
          expect(
            serialized.containsKey('data'),
            isFalse,
            reason: 'Iteration $i: Serialized error response should not contain data field',
          );
        }
      },
    );

    // Property test for empty results
    test(
      'for any valid JSON response with empty result array, '
      'parsing should handle it correctly without errors',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate response with empty results
          final json = {
            'status': 'success',
            'data': {
              'resultType': random.nextBool() ? 'vector' : 'matrix',
              'result': [],
            },
          };
          
          // Parse the JSON
          final response = PrometheusResponse.fromJson(json);
          
          // Property 1: Should parse successfully
          expect(
            response.status,
            equals('success'),
            reason: 'Iteration $i: Status should be "success"',
          );
          
          expect(
            response.isSuccess,
            isTrue,
            reason: 'Iteration $i: isSuccess should be true',
          );
          
          // Property 2: Data should not be null
          expect(
            response.data,
            isNotNull,
            reason: 'Iteration $i: Data should not be null',
          );
          
          // Property 3: Result should be empty list
          expect(
            response.data!.result,
            isEmpty,
            reason: 'Iteration $i: Result should be empty list',
          );
          
          // Property 4: Round-trip should preserve empty result
          final serialized = response.toJson();
          expect(
            serialized['data']['result'],
            isEmpty,
            reason: 'Iteration $i: Round-trip should preserve empty result',
          );
        }
      },
    );

    // Property test for numeric metric label values
    test(
      'for any metric labels with numeric values, '
      'parsing should convert them to strings correctly',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate result with numeric metric values
          final numericPort = faker.randomGenerator.integer(65535, min: 1024);
          final numericCode = faker.randomGenerator.integer(599, min: 100);
          
          final json = {
            'status': 'success',
            'data': {
              'resultType': 'vector',
              'result': [
                {
                  'metric': {
                    'instance': 'localhost:9090',
                    'port': numericPort, // numeric value
                    'code': numericCode, // numeric value
                  },
                  'value': [generateRandomTimestamp(), generateRandomMetricValue()],
                }
              ],
            },
          };
          
          // Parse the JSON
          final response = PrometheusResponse.fromJson(json);
          
          // Property: Numeric values should be converted to strings
          final result = response.data!.result[0];
          
          expect(
            result.metric['port'],
            equals(numericPort.toString()),
            reason: 'Iteration $i: Numeric port should be converted to string',
          );
          
          expect(
            result.metric['code'],
            equals(numericCode.toString()),
            reason: 'Iteration $i: Numeric code should be converted to string',
          );
          
          // Verify they are strings, not numbers
          expect(
            result.metric['port'],
            isA<String>(),
            reason: 'Iteration $i: Port should be a String type',
          );
          
          expect(
            result.metric['code'],
            isA<String>(),
            reason: 'Iteration $i: Code should be a String type',
          );
        }
      },
    );

    // Property test for instantValue extraction
    test(
      'for any instant query result with valid value, '
      'instantValue getter should correctly extract the numeric value',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate random value
          final numericValue = random.nextDouble() * 1000;
          final stringValue = numericValue.toStringAsFixed(2);
          
          // Test with string value
          final resultWithString = PrometheusResult(
            metric: const {'instance': 'host1'},
            value: [0.0, stringValue],
          );
          
          final extractedFromString = resultWithString.instantValue;
          
          expect(
            extractedFromString,
            isNotNull,
            reason: 'Iteration $i: instantValue should not be null for string value',
          );
          
          // Test with numeric value
          final resultWithNumber = PrometheusResult(
            metric: const {'instance': 'host1'},
            value: [generateRandomTimestamp(), numericValue],
          );
          
          final extractedFromNumber = resultWithNumber.instantValue;
          
          expect(
            extractedFromNumber,
            isNotNull,
            reason: 'Iteration $i: instantValue should not be null for numeric value',
          );
          
          expect(
            extractedFromNumber,
            equals(numericValue),
            reason: 'Iteration $i: instantValue should match original numeric value',
          );
        }
      },
    );

    // Property test for instantTimestamp extraction
    test(
      'for any instant query result with valid timestamp, '
      'instantTimestamp getter should correctly extract the DateTime',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate random timestamp (in seconds)
          final timestampSeconds = generateRandomTimestamp();
          
          final result = PrometheusResult(
            metric: const {'instance': 'host1'},
            value: [timestampSeconds, '1.0'],
          );
          
          final extractedTimestamp = result.instantTimestamp;
          
          expect(
            extractedTimestamp,
            isNotNull,
            reason: 'Iteration $i: instantTimestamp should not be null',
          );
          
          // Verify timestamp matches (Prometheus uses seconds, DateTime uses milliseconds)
          final expectedMillis = timestampSeconds * 1000;
          expect(
            extractedTimestamp!.millisecondsSinceEpoch,
            equals(expectedMillis),
            reason: 'Iteration $i: instantTimestamp should match original timestamp',
          );
        }
      },
    );

    // Property test for invalid value handling
    test(
      'for any instant query result with invalid value, '
      'instantValue getter should return null or NaN',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate invalid values (note: "NaN" and "Infinity" are valid double strings in Dart)
          final invalidValues = [
            'invalid',
            'not-a-number',
            faker.lorem.word(),
            '',
            'abc123',
          ];
          
          final invalidValue = invalidValues[random.nextInt(invalidValues.length)];
          
          final result = PrometheusResult(
            metric: const {'instance': 'host1'},
            value: [0.0, invalidValue],
          );
          
          final extractedValue = result.instantValue;
          
          expect(
            extractedValue,
            isNull,
            reason: 'Iteration $i: instantValue should be null for invalid value "$invalidValue"',
          );
        }
      },
    );

    // Property test for missing value/values handling
    test(
      'for any result without value or values fields, '
      'getters should return null without throwing exceptions',
      () async {
        for (int i = 0; i < 100; i++) {
          // Create result without value or values
          const result = PrometheusResult(
            metric: {},
            value: null,
            values: null,
          );
          
          // Should not throw exceptions
          expect(
            () => result.instantValue,
            returnsNormally,
            reason: 'Iteration $i: instantValue should not throw for null value',
          );
          
          expect(
            () => result.instantTimestamp,
            returnsNormally,
            reason: 'Iteration $i: instantTimestamp should not throw for null value',
          );
          
          // Should return null
          expect(
            result.instantValue,
            isNull,
            reason: 'Iteration $i: instantValue should be null when value is null',
          );
          
          expect(
            result.instantTimestamp,
            isNull,
            reason: 'Iteration $i: instantTimestamp should be null when value is null',
          );
        }
      },
    );

    // Property test for idempotency
    test(
      'for any valid JSON response, '
      'parsing multiple times should produce identical results',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate random JSON
          final json = random.nextBool()
              ? generateInstantQueryJson()
              : generateRangeQueryJson();
          
          // Parse multiple times
          final response1 = PrometheusResponse.fromJson(json);
          final response2 = PrometheusResponse.fromJson(json);
          final response3 = PrometheusResponse.fromJson(json);
          
          // All should have same status
          expect(
            response1.status,
            equals(response2.status),
            reason: 'Iteration $i: Multiple parses should have same status',
          );
          
          expect(
            response2.status,
            equals(response3.status),
            reason: 'Iteration $i: Multiple parses should have same status',
          );
          
          // All should have same result count
          expect(
            response1.data!.result.length,
            equals(response2.data!.result.length),
            reason: 'Iteration $i: Multiple parses should have same result count',
          );
          
          expect(
            response2.data!.result.length,
            equals(response3.data!.result.length),
            reason: 'Iteration $i: Multiple parses should have same result count',
          );
          
          // Serialized JSON should be identical
          final serialized1 = response1.toJson();
          final serialized2 = response2.toJson();
          final serialized3 = response3.toJson();
          
          expect(
            serialized1.toString(),
            equals(serialized2.toString()),
            reason: 'Iteration $i: Multiple parses should produce identical serialized JSON',
          );
          
          expect(
            serialized2.toString(),
            equals(serialized3.toString()),
            reason: 'Iteration $i: Multiple parses should produce identical serialized JSON',
          );
        }
      },
    );
  });
}
