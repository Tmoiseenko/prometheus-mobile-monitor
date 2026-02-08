/// Example usage of PrometheusApiClient
/// 
/// This file demonstrates how to use the PrometheusApiClient to interact
/// with a Prometheus server.

import 'package:prometheus_mobile_monitor/features/metrics/data/datasources/prometheus_api_client.dart';

void main() async {
  // Create an instance of the API client
  final apiClient = PrometheusApiClient();
  
  const serverUrl = 'http://localhost:9090';
  
  // Example 1: Check server health
  print('Checking server health...');
  final healthResult = await apiClient.checkHealth(serverUrl);
  healthResult.fold(
    (failure) => print('Health check failed: ${failure.message}'),
    (isHealthy) => print('Server is healthy: $isHealthy'),
  );
  
  // Example 2: Perform an instant query
  print('\nPerforming instant query...');
  const promQL = 'up';
  final queryResult = await apiClient.query(serverUrl, promQL);
  queryResult.fold(
    (failure) => print('Query failed: ${failure.message}'),
    (response) {
      print('Query successful!');
      print('Result type: ${response.data?.resultType}');
      print('Number of results: ${response.data?.result.length}');
      
      // Print each result
      for (final result in response.data?.result ?? []) {
        print('  Metric: ${result.metric}');
        print('  Value: ${result.instantValue}');
        print('  Timestamp: ${result.instantTimestamp}');
      }
    },
  );
  
  // Example 3: Perform a range query
  print('\nPerforming range query...');
  final now = DateTime.now();
  final oneHourAgo = now.subtract(const Duration(hours: 1));
  
  final rangeResult = await apiClient.queryRange(
    serverUrl,
    'node_cpu_seconds_total{mode="idle"}',
    start: oneHourAgo,
    end: now,
    step: '15s',
  );
  
  rangeResult.fold(
    (failure) => print('Range query failed: ${failure.message}'),
    (response) {
      print('Range query successful!');
      print('Result type: ${response.data?.resultType}');
      
      for (final result in response.data?.result ?? []) {
        print('  Metric: ${result.metric}');
        print('  Number of data points: ${result.values?.length ?? 0}');
        
        // Print first few data points
        if (result.values != null && result.values!.isNotEmpty) {
          print('  First data point: ${result.values!.first}');
          print('  Last data point: ${result.values!.last}');
        }
      }
    },
  );
  
  // Example 4: Query CPU usage
  print('\nQuerying CPU usage...');
  const cpuQuery = '''
    100 - (avg by (instance) (rate(node_cpu_seconds_total{mode="idle",instance="localhost:9100"}[5m])) * 100)
  ''';
  
  final cpuResult = await apiClient.query(serverUrl, cpuQuery);
  cpuResult.fold(
    (failure) => print('CPU query failed: ${failure.message}'),
    (response) {
      if (response.data?.result.isNotEmpty ?? false) {
        final cpuUsage = response.data!.result.first.instantValue;
        print('CPU Usage: ${cpuUsage?.toStringAsFixed(2)}%');
      } else {
        print('No CPU data available');
      }
    },
  );
  
  // Example 5: Query RAM usage
  print('\nQuerying RAM usage...');
  const ramQuery = '''
    100 * (1 - (node_memory_MemAvailable_bytes{instance="localhost:9100"} / node_memory_MemTotal_bytes{instance="localhost:9100"}))
  ''';
  
  final ramResult = await apiClient.query(serverUrl, ramQuery);
  ramResult.fold(
    (failure) => print('RAM query failed: ${failure.message}'),
    (response) {
      if (response.data?.result.isNotEmpty ?? false) {
        final ramUsage = response.data!.result.first.instantValue;
        print('RAM Usage: ${ramUsage?.toStringAsFixed(2)}%');
      } else {
        print('No RAM data available');
      }
    },
  );
  
  // Example 6: Get list of targets (hosts)
  print('\nGetting list of targets...');
  final targetsResult = await apiClient.getTargets(serverUrl);
  targetsResult.fold(
    (failure) => print('Failed to get targets: ${failure.message}'),
    (targets) {
      print('Found ${targets.length} targets:');
      for (final target in targets) {
        final labels = target['labels'] as Map<String, dynamic>;
        final instance = labels['instance'];
        final job = labels['job'];
        final health = target['health'];
        final scrapeUrl = target['scrapeUrl'];
        
        print('  Target:');
        print('    Instance: $instance');
        print('    Job: $job');
        print('    Health: $health');
        print('    Scrape URL: $scrapeUrl');
        
        // Print additional labels if present
        final additionalLabels = Map<String, dynamic>.from(labels)
          ..remove('instance')
          ..remove('job');
        
        if (additionalLabels.isNotEmpty) {
          print('    Additional labels: $additionalLabels');
        }
      }
    },
  );
  
  // Example 7: Handle different error types
  print('\nTesting error handling...');
  
  // Test with invalid URL
  final invalidUrlResult = await apiClient.checkHealth('http://invalid-server:9999');
  invalidUrlResult.fold(
    (failure) {
      print('Expected error occurred:');
      print('  Type: ${failure.runtimeType}');
      print('  Message: ${failure.message}');
      print('  Code: ${failure.code}');
    },
    (_) => print('Unexpected success'),
  );
  
  // Test with invalid PromQL
  final invalidQueryResult = await apiClient.query(serverUrl, 'invalid{{{query');
  invalidQueryResult.fold(
    (failure) {
      print('\nInvalid query error:');
      print('  Type: ${failure.runtimeType}');
      print('  Message: ${failure.message}');
    },
    (_) => print('Unexpected success'),
  );
}

/// Example: Using PrometheusApiClient in a repository
class ExampleMetricsRepository {
  final PrometheusApiClient _apiClient;
  
  ExampleMetricsRepository(this._apiClient);
  
  /// Get list of available hosts from Prometheus
  Future<List<HostInfo>> getAvailableHosts(String serverUrl) async {
    final result = await _apiClient.getTargets(serverUrl);
    
    return result.fold(
      (failure) {
        print('Failed to get hosts: ${failure.message}');
        return [];
      },
      (targets) {
        return targets.map((target) {
          final labels = target['labels'] as Map<String, dynamic>;
          final instance = labels['instance'] as String? ?? 'unknown';
          final job = labels['job'] as String? ?? 'unknown';
          final health = target['health'] as String? ?? 'unknown';
          
          // Extract additional labels
          final additionalLabels = Map<String, String>.from(
            labels.map((key, value) => MapEntry(key, value.toString())),
          )
            ..remove('instance')
            ..remove('job');
          
          return HostInfo(
            instance: instance,
            job: job,
            health: health,
            labels: additionalLabels,
          );
        }).toList();
      },
    );
  }
  
  /// Get current CPU usage for a specific instance
  Future<double?> getCpuUsage(String serverUrl, String instance) async {
    final query = '''
      100 - (avg by (instance) (rate(node_cpu_seconds_total{mode="idle",instance="$instance"}[5m])) * 100)
    ''';
    
    final result = await _apiClient.query(serverUrl, query);
    
    return result.fold(
      (failure) {
        // Log error or handle it
        print('Failed to get CPU usage: ${failure.message}');
        return null;
      },
      (response) {
        if (response.data?.result.isNotEmpty ?? false) {
          return response.data!.result.first.instantValue;
        }
        return null;
      },
    );
  }
  
  /// Get CPU usage over time
  Future<List<DataPoint>> getCpuUsageHistory(
    String serverUrl,
    String instance,
    Duration period,
  ) async {
    final now = DateTime.now();
    final start = now.subtract(period);
    
    final query = '''
      100 - (avg by (instance) (rate(node_cpu_seconds_total{mode="idle",instance="$instance"}[5m])) * 100)
    ''';
    
    final result = await _apiClient.queryRange(
      serverUrl,
      query,
      start: start,
      end: now,
      step: _calculateStep(period),
    );
    
    return result.fold(
      (failure) {
        print('Failed to get CPU history: ${failure.message}');
        return [];
      },
      (response) {
        if (response.data?.result.isEmpty ?? true) {
          return [];
        }
        
        final values = response.data!.result.first.values ?? [];
        return values.map((point) {
          final timestamp = DateTime.fromMillisecondsSinceEpoch(
            ((point[0] as num) * 1000).toInt(),
          );
          final value = double.tryParse(point[1].toString()) ?? 0.0;
          return DataPoint(timestamp, value);
        }).toList();
      },
    );
  }
  
  /// Calculate appropriate step size based on period
  String _calculateStep(Duration period) {
    if (period.inHours <= 1) {
      return '15s';
    } else if (period.inHours <= 6) {
      return '1m';
    } else if (period.inHours <= 24) {
      return '5m';
    } else {
      return '15m';
    }
  }
}

class HostInfo {
  final String instance;
  final String job;
  final String health;
  final Map<String, String> labels;
  
  HostInfo({
    required this.instance,
    required this.job,
    required this.health,
    required this.labels,
  });
  
  @override
  String toString() => 'HostInfo($instance, job: $job, health: $health)';
}

class DataPoint {
  final DateTime timestamp;
  final double value;
  
  DataPoint(this.timestamp, this.value);
  
  @override
  String toString() => 'DataPoint($timestamp, $value)';
}
