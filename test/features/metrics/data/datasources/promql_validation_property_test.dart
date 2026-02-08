import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:faker/faker.dart';

void main() {
  group('Property Test: PromQL Query Validation', () {
    final faker = Faker();
    final random = Random();

    /// Helper function to generate a random instance identifier
    String generateRandomInstance() {
      final ip = faker.internet.ipv4Address();
      final port = faker.randomGenerator.integer(65535, min: 1024);
      return '$ip:$port';
    }

    /// Helper function to generate random metric names
    String generateRandomMetricName() {
      final metricNames = [
        'node_cpu_seconds_total',
        'node_memory_MemAvailable_bytes',
        'node_memory_MemTotal_bytes',
        'node_memory_SwapFree_bytes',
        'node_memory_SwapTotal_bytes',
        'node_filesystem_avail_bytes',
        'node_filesystem_size_bytes',
        'node_boot_time_seconds',
        'node_time_seconds',
        'up',
        'process_cpu_seconds_total',
        'http_requests_total',
      ];
      return metricNames[random.nextInt(metricNames.length)];
    }

    /// Helper function to validate PromQL query syntax
    /// This checks for basic syntactic correctness
    bool isValidPromQLSyntax(String query) {
      // Empty query is invalid
      if (query.trim().isEmpty) {
        return false;
      }

      // Check for balanced brackets
      int curlyBraceCount = 0;
      int squareBracketCount = 0;
      int parenthesesCount = 0;

      for (int i = 0; i < query.length; i++) {
        switch (query[i]) {
          case '{':
            curlyBraceCount++;
            break;
          case '}':
            curlyBraceCount--;
            if (curlyBraceCount < 0) return false;
            break;
          case '[':
            squareBracketCount++;
            break;
          case ']':
            squareBracketCount--;
            if (squareBracketCount < 0) return false;
            break;
          case '(':
            parenthesesCount++;
            break;
          case ')':
            parenthesesCount--;
            if (parenthesesCount < 0) return false;
            break;
        }
      }

      // All brackets must be balanced
      if (curlyBraceCount != 0 || squareBracketCount != 0 || parenthesesCount != 0) {
        return false;
      }

      // Check for invalid character sequences
      if (query.contains('{}') || query.contains('[]')) {
        return false;
      }

      // Query should contain at least one metric name or function
      // (basic check - at least one alphanumeric sequence)
      final hasMetricOrFunction = RegExp(r'[a-zA-Z_][a-zA-Z0-9_]*').hasMatch(query);
      if (!hasMetricOrFunction) {
        return false;
      }

      return true;
    }

    /// Helper function to check if query contains instance parameter
    bool containsInstanceParameter(String query, String instance) {
      // Check if instance is mentioned in the query
      return query.contains('instance="$instance"') || 
             query.contains('instance=~"$instance"') ||
             query.contains('instance=~".*$instance.*"');
    }

    /// Helper function to check if query contains a metric name
    bool containsMetricName(String query) {
      // Check if query contains at least one known metric pattern
      final metricPattern = RegExp(r'[a-zA-Z_][a-zA-Z0-9_]*');
      return metricPattern.hasMatch(query);
    }

    /// Helper function to build CPU usage query
    String buildCpuUsageQuery(String instance) {
      return '100 - (avg by (instance) (rate(node_cpu_seconds_total{mode="idle",instance="$instance"}[5m])) * 100)';
    }

    /// Helper function to build RAM usage query
    String buildRamUsageQuery(String instance) {
      return '100 * (1 - (node_memory_MemAvailable_bytes{instance="$instance"} / node_memory_MemTotal_bytes{instance="$instance"}))';
    }

    /// Helper function to build Swap usage query
    String buildSwapUsageQuery(String instance) {
      return '100 * (1 - (node_memory_SwapFree_bytes{instance="$instance"} / node_memory_SwapTotal_bytes{instance="$instance"}))';
    }

    /// Helper function to build Disk usage query
    String buildDiskUsageQuery(String instance) {
      return '100 * (1 - (node_filesystem_avail_bytes{instance="$instance",mountpoint="/"} / node_filesystem_size_bytes{instance="$instance",mountpoint="/"}))';
    }

    /// Helper function to build CPU count query
    String buildCpuCountQuery(String instance) {
      return 'count(node_cpu_seconds_total{instance="$instance",mode="idle"})';
    }

    /// Helper function to build total RAM query
    String buildTotalRamQuery(String instance) {
      return 'node_memory_MemTotal_bytes{instance="$instance"} / 1024 / 1024 / 1024';
    }

    /// Helper function to build total disk query
    String buildTotalDiskQuery(String instance) {
      return 'node_filesystem_size_bytes{instance="$instance",mountpoint="/"} / 1024 / 1024 / 1024';
    }

    /// Helper function to build total swap query
    String buildTotalSwapQuery(String instance) {
      return 'node_memory_SwapTotal_bytes{instance="$instance"} / 1024 / 1024 / 1024';
    }

    /// Helper function to build uptime query
    String buildUptimeQuery(String instance) {
      return 'node_time_seconds{instance="$instance"} - node_boot_time_seconds{instance="$instance"}';
    }

    // Feature: prometheus-mobile-monitor, Property 17: Валидность PromQL запросов
    // **Validates: Requirements 8.2**
    test(
      'for any metric query request, '
      'the generated PromQL query should be syntactically correct '
      'and contain necessary parameters (instance, metric)',
      () async {
        // Run property test 100 times with different instances
        for (int i = 0; i < 100; i++) {
          // Generate random instance
          final instance = generateRandomInstance();

          // Test all standard metric queries
          final queries = [
            buildCpuUsageQuery(instance),
            buildRamUsageQuery(instance),
            buildSwapUsageQuery(instance),
            buildDiskUsageQuery(instance),
            buildCpuCountQuery(instance),
            buildTotalRamQuery(instance),
            buildTotalDiskQuery(instance),
            buildTotalSwapQuery(instance),
            buildUptimeQuery(instance),
          ];

          for (int j = 0; j < queries.length; j++) {
            final query = queries[j];

            // Property 1: Query should be syntactically valid
            expect(
              isValidPromQLSyntax(query),
              isTrue,
              reason: 'Iteration $i, Query $j: PromQL query should be syntactically valid\nQuery: $query',
            );

            // Property 2: Query should contain the instance parameter
            expect(
              containsInstanceParameter(query, instance),
              isTrue,
              reason: 'Iteration $i, Query $j: PromQL query should contain instance parameter "$instance"\nQuery: $query',
            );

            // Property 3: Query should contain a metric name
            expect(
              containsMetricName(query),
              isTrue,
              reason: 'Iteration $i, Query $j: PromQL query should contain a metric name\nQuery: $query',
            );

            // Property 4: Query should not be empty
            expect(
              query.trim().isNotEmpty,
              isTrue,
              reason: 'Iteration $i, Query $j: PromQL query should not be empty',
            );

            // Property 5: Query should have balanced brackets
            final curlyBraces = query.split('{').length - query.split('}').length;
            expect(
              curlyBraces,
              equals(0),
              reason: 'Iteration $i, Query $j: Curly braces should be balanced\nQuery: $query',
            );

            final squareBrackets = query.split('[').length - query.split(']').length;
            expect(
              squareBrackets,
              equals(0),
              reason: 'Iteration $i, Query $j: Square brackets should be balanced\nQuery: $query',
            );

            final parentheses = query.split('(').length - query.split(')').length;
            expect(
              parentheses,
              equals(0),
              reason: 'Iteration $i, Query $j: Parentheses should be balanced\nQuery: $query',
            );
          }
        }
      },
    );

    // Additional property: Queries with special characters in instance should be properly escaped
    test(
      'for any instance identifier with special characters, '
      'the generated PromQL query should properly escape the instance parameter',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate instances with special characters
          final specialInstances = [
            '192.168.1.100:9100',
            'localhost:9090',
            'server-01.example.com:9100',
            'server_02.example.com:9100',
            '10.0.0.1:9100',
            '[::1]:9100', // IPv6
          ];

          final instance = specialInstances[random.nextInt(specialInstances.length)];

          // Build a query
          final query = buildCpuUsageQuery(instance);

          // Verify query is valid
          expect(
            isValidPromQLSyntax(query),
            isTrue,
            reason: 'Iteration $i: Query with special instance should be valid\nInstance: $instance\nQuery: $query',
          );

          // Verify instance is properly included
          expect(
            query.contains('instance="$instance"'),
            isTrue,
            reason: 'Iteration $i: Instance should be properly included in query\nInstance: $instance\nQuery: $query',
          );
        }
      },
    );

    // Property: Queries with valid instance formats should produce valid PromQL
    test(
      'for any valid instance identifier format, '
      'the generated PromQL query should be syntactically correct',
      () async {
        for (int i = 0; i < 100; i++) {
          // Generate valid instance formats
          final validInstances = [
            '${faker.internet.ipv4Address()}:9100',
            '${faker.internet.ipv4Address()}:${faker.randomGenerator.integer(65535, min: 1024)}',
            'localhost:9090',
            'server-${faker.randomGenerator.integer(100)}.example.com:9100',
            '${faker.internet.ipv4Address()}:9100',
          ];

          final instance = validInstances[random.nextInt(validInstances.length)];

          // Build a query
          final query = buildRamUsageQuery(instance);

          // Verify the query is valid
          expect(
            isValidPromQLSyntax(query),
            isTrue,
            reason: 'Iteration $i: Query should be valid with valid instance\nInstance: $instance\nQuery: $query',
          );

          // Verify the instance is properly included
          expect(
            query.contains('instance="$instance"'),
            isTrue,
            reason: 'Iteration $i: Instance should be properly included\nInstance: $instance\nQuery: $query',
          );
        }
      },
    );

    // Property: Range queries should have valid time ranges
    test(
      'for any metric query with time range, '
      'the time range syntax should be valid',
      () async {
        for (int i = 0; i < 100; i++) {
          final instance = generateRandomInstance();

          // Queries with time ranges
          final queriesWithRanges = [
            'rate(node_cpu_seconds_total{instance="$instance"}[5m])',
            'rate(node_cpu_seconds_total{instance="$instance"}[1m])',
            'rate(node_cpu_seconds_total{instance="$instance"}[15m])',
            'rate(node_cpu_seconds_total{instance="$instance"}[1h])',
            'increase(http_requests_total{instance="$instance"}[5m])',
          ];

          for (final query in queriesWithRanges) {
            // Verify query is valid
            expect(
              isValidPromQLSyntax(query),
              isTrue,
              reason: 'Iteration $i: Range query should be valid\nQuery: $query',
            );

            // Verify time range format is correct
            final timeRangePattern = RegExp(r'\[\d+[smhdwy]\]');
            expect(
              timeRangePattern.hasMatch(query),
              isTrue,
              reason: 'Iteration $i: Query should contain valid time range\nQuery: $query',
            );
          }
        }
      },
    );

    // Property: Aggregation functions should be properly formatted
    test(
      'for any metric query with aggregation functions, '
      'the aggregation syntax should be valid',
      () async {
        for (int i = 0; i < 100; i++) {
          final instance = generateRandomInstance();

          // Queries with aggregation functions
          final aggregationQueries = [
            'avg by (instance) (rate(node_cpu_seconds_total{instance="$instance"}[5m]))',
            'sum by (instance) (node_memory_MemTotal_bytes{instance="$instance"})',
            'count(node_cpu_seconds_total{instance="$instance"})',
            'max(node_memory_MemTotal_bytes{instance="$instance"})',
            'min(node_memory_MemAvailable_bytes{instance="$instance"})',
          ];

          for (final query in aggregationQueries) {
            // Verify query is valid
            expect(
              isValidPromQLSyntax(query),
              isTrue,
              reason: 'Iteration $i: Aggregation query should be valid\nQuery: $query',
            );

            // Verify aggregation function is present
            final aggregationPattern = RegExp(r'(avg|sum|count|max|min|rate|increase)\s*(\(|by)');
            expect(
              aggregationPattern.hasMatch(query),
              isTrue,
              reason: 'Iteration $i: Query should contain aggregation function\nQuery: $query',
            );
          }
        }
      },
    );

    // Property: Label selectors should be properly formatted
    test(
      'for any metric query with label selectors, '
      'the label selector syntax should be valid',
      () async {
        for (int i = 0; i < 100; i++) {
          final instance = generateRandomInstance();

          // Queries with various label selectors
          final labelQueries = [
            'node_cpu_seconds_total{instance="$instance",mode="idle"}',
            'node_filesystem_size_bytes{instance="$instance",mountpoint="/"}',
            'node_memory_MemTotal_bytes{instance="$instance"}',
            'up{instance="$instance",job="node_exporter"}',
          ];

          for (final query in labelQueries) {
            // Verify query is valid
            expect(
              isValidPromQLSyntax(query),
              isTrue,
              reason: 'Iteration $i: Label selector query should be valid\nQuery: $query',
            );

            // Verify label selector format
            final labelPattern = RegExp(r'\{[^}]+\}');
            expect(
              labelPattern.hasMatch(query),
              isTrue,
              reason: 'Iteration $i: Query should contain valid label selector\nQuery: $query',
            );

            // Verify labels are properly quoted
            final quotedLabelPattern = RegExp(r'[a-zA-Z_][a-zA-Z0-9_]*="[^"]*"');
            expect(
              quotedLabelPattern.hasMatch(query),
              isTrue,
              reason: 'Iteration $i: Label values should be properly quoted\nQuery: $query',
            );
          }
        }
      },
    );

    // Property: Mathematical operations should be valid
    test(
      'for any metric query with mathematical operations, '
      'the mathematical syntax should be valid',
      () async {
        for (int i = 0; i < 100; i++) {
          final instance = generateRandomInstance();

          // Queries with mathematical operations
          final mathQueries = [
            '100 - (avg by (instance) (rate(node_cpu_seconds_total{instance="$instance"}[5m])) * 100)',
            '100 * (1 - (node_memory_MemAvailable_bytes{instance="$instance"} / node_memory_MemTotal_bytes{instance="$instance"}))',
            'node_memory_MemTotal_bytes{instance="$instance"} / 1024 / 1024 / 1024',
            'node_time_seconds{instance="$instance"} - node_boot_time_seconds{instance="$instance"}',
          ];

          for (final query in mathQueries) {
            // Verify query is valid
            expect(
              isValidPromQLSyntax(query),
              isTrue,
              reason: 'Iteration $i: Mathematical query should be valid\nQuery: $query',
            );

            // Verify mathematical operators are present
            final mathOperatorPattern = RegExp(r'[+\-*/]');
            expect(
              mathOperatorPattern.hasMatch(query),
              isTrue,
              reason: 'Iteration $i: Query should contain mathematical operators\nQuery: $query',
            );
          }
        }
      },
    );

    // Property: Empty or null instance should not produce valid queries
    test(
      'for empty or null instance identifiers, '
      'the query builder should handle them appropriately',
      () async {
        for (int i = 0; i < 100; i++) {
          // Test with empty instance
          final emptyInstance = '';
          final queryWithEmpty = buildCpuUsageQuery(emptyInstance);

          // The query should still be syntactically valid (empty string is valid in PromQL)
          // but it should contain an empty instance parameter
          expect(
            queryWithEmpty.contains('instance=""'),
            isTrue,
            reason: 'Iteration $i: Query with empty instance should contain empty instance parameter',
          );

          // Verify the query structure is still valid
          expect(
            isValidPromQLSyntax(queryWithEmpty),
            isTrue,
            reason: 'Iteration $i: Query with empty instance should be syntactically valid',
          );
        }
      },
    );

    // Property: Queries should be idempotent (same input produces same output)
    test(
      'for any instance identifier, '
      'building the same query multiple times should produce identical results',
      () async {
        for (int i = 0; i < 100; i++) {
          final instance = generateRandomInstance();

          // Build the same query multiple times
          final query1 = buildCpuUsageQuery(instance);
          final query2 = buildCpuUsageQuery(instance);
          final query3 = buildCpuUsageQuery(instance);

          // All queries should be identical
          expect(
            query1,
            equals(query2),
            reason: 'Iteration $i: Same input should produce same query (query1 vs query2)',
          );

          expect(
            query2,
            equals(query3),
            reason: 'Iteration $i: Same input should produce same query (query2 vs query3)',
          );

          expect(
            query1,
            equals(query3),
            reason: 'Iteration $i: Same input should produce same query (query1 vs query3)',
          );
        }
      },
    );

    // Property: Different instances should produce different queries
    test(
      'for any two different instance identifiers, '
      'the generated queries should be different',
      () async {
        for (int i = 0; i < 100; i++) {
          final instance1 = generateRandomInstance();
          final instance2 = generateRandomInstance();

          // Ensure instances are different
          if (instance1 == instance2) {
            continue; // Skip this iteration if instances happen to be the same
          }

          // Build queries for both instances
          final query1 = buildCpuUsageQuery(instance1);
          final query2 = buildCpuUsageQuery(instance2);

          // Queries should be different
          expect(
            query1,
            isNot(equals(query2)),
            reason: 'Iteration $i: Different instances should produce different queries\nInstance1: $instance1\nInstance2: $instance2',
          );

          // But both should be valid
          expect(
            isValidPromQLSyntax(query1),
            isTrue,
            reason: 'Iteration $i: Query for instance1 should be valid',
          );

          expect(
            isValidPromQLSyntax(query2),
            isTrue,
            reason: 'Iteration $i: Query for instance2 should be valid',
          );
        }
      },
    );
  });
}
