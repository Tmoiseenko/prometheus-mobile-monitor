# Prometheus API Client

This directory contains the `PrometheusApiClient` class, which provides a clean interface for interacting with the Prometheus HTTP API.

## Overview

The `PrometheusApiClient` is responsible for:
- Executing instant queries (single point-in-time metrics)
- Executing range queries (time series data)
- Checking server health/availability
- Handling network errors and converting them to domain-specific `Failure` types

## Features

### ✅ Configured Timeouts
- Connection timeout: 10 seconds
- Send timeout: 10 seconds
- Receive timeout: 10 seconds

### ✅ Error Handling
All methods return `Either<Failure, T>` for functional error handling:
- `NetworkFailure` - Connection issues, timeouts, SSL errors
- `ServerFailure` - HTTP 4xx/5xx errors, Prometheus API errors
- `ParsingFailure` - JSON parsing errors

### ✅ Comprehensive DioException Handling
- Connection timeout
- Send/receive timeout
- Connection errors
- Bad responses (4xx, 5xx)
- Cancelled requests
- Bad certificates
- Unknown errors

## API Methods

### `query(serverUrl, promQL, {time})`

Performs an instant query against Prometheus.

**Parameters:**
- `serverUrl` (String) - Base URL of the Prometheus server (e.g., "http://localhost:9090")
- `promQL` (String) - PromQL query string
- `time` (DateTime?, optional) - Evaluation timestamp (defaults to current time)

**Returns:** `Future<Either<Failure, PrometheusResponse>>`

**Example:**
```dart
final result = await apiClient.query(
  'http://localhost:9090',
  'up{instance="localhost:9100"}',
);

result.fold(
  (failure) => print('Error: ${failure.message}'),
  (response) => print('Value: ${response.data?.result.first.instantValue}'),
);
```

### `queryRange(serverUrl, promQL, {start, end, step})`

Performs a range query against Prometheus for time series data.

**Parameters:**
- `serverUrl` (String) - Base URL of the Prometheus server
- `promQL` (String) - PromQL query string
- `start` (DateTime) - Start timestamp
- `end` (DateTime) - End timestamp
- `step` (String) - Query resolution step (e.g., "15s", "1m", "5m")

**Returns:** `Future<Either<Failure, PrometheusResponse>>`

**Example:**
```dart
final now = DateTime.now();
final oneHourAgo = now.subtract(Duration(hours: 1));

final result = await apiClient.queryRange(
  'http://localhost:9090',
  'node_cpu_seconds_total{mode="idle"}',
  start: oneHourAgo,
  end: now,
  step: '15s',
);

result.fold(
  (failure) => print('Error: ${failure.message}'),
  (response) {
    final values = response.data?.result.first.values;
    print('Got ${values?.length} data points');
  },
);
```

### `checkHealth(serverUrl)`

Checks if a Prometheus server is healthy and available.

**Parameters:**
- `serverUrl` (String) - Base URL of the Prometheus server

**Returns:** `Future<Either<Failure, bool>>`

**Example:**
```dart
final result = await apiClient.checkHealth('http://localhost:9090');

result.fold(
  (failure) => print('Server unavailable: ${failure.message}'),
  (isHealthy) => print('Server is healthy: $isHealthy'),
);
```

### `getTargets(serverUrl)`

Gets the list of targets (hosts) from Prometheus.

**Parameters:**
- `serverUrl` (String) - Base URL of the Prometheus server

**Returns:** `Future<Either<Failure, List<Map<String, dynamic>>>>`

Each target in the list contains:
- `labels` (Map<String, String>) - Target labels including `instance`, `job`, etc.
- `health` (String) - Health status: "up", "down", or "unknown"
- `scrapeUrl` (String) - URL being scraped
- `scrapePool` (String) - Name of the scrape pool
- `lastError` (String) - Last error message (empty if no error)
- `lastScrape` (String) - Timestamp of last scrape
- `lastScrapeDuration` (double) - Duration of last scrape in seconds
- `discoveredLabels` (Map<String, String>) - Labels discovered during service discovery

**Example:**
```dart
final result = await apiClient.getTargets('http://localhost:9090');

result.fold(
  (failure) => print('Failed to get targets: ${failure.message}'),
  (targets) {
    for (final target in targets) {
      final labels = target['labels'] as Map<String, dynamic>;
      final instance = labels['instance'];
      final health = target['health'];
      print('Target: $instance, Health: $health');
    }
  },
);
```

## Data Models

### PrometheusResponse

Represents the top-level response from Prometheus API.

**Fields:**
- `status` (String) - "success" or "error"
- `data` (PrometheusData?) - Query results (null for errors)
- `errorType` (String?) - Error type if status is "error"
- `error` (String?) - Error message if status is "error"

**Methods:**
- `isSuccess` (bool) - Returns true if status is "success"

### PrometheusData

Contains the actual query results.

**Fields:**
- `resultType` (String) - "vector" for instant queries, "matrix" for range queries
- `result` (List<PrometheusResult>) - Array of metric results

### PrometheusResult

Represents a single metric result.

**Fields:**
- `metric` (Map<String, String>) - Metric labels
- `value` (List<dynamic>?) - [timestamp, value] for instant queries
- `values` (List<List<dynamic>>?) - [[timestamp, value], ...] for range queries

**Helper Methods:**
- `instantValue` (double?) - Extracts numeric value from instant query
- `instantTimestamp` (DateTime?) - Extracts timestamp from instant query

## Error Types

### NetworkFailure
Occurs when there are network-related issues:
- Connection timeout
- Connection refused
- No internet connection
- SSL certificate errors
- Request cancelled

**Codes:**
- `TIMEOUT` - Connection/send/receive timeout
- `CONNECTION_ERROR` - Unable to reach server
- `CANCELLED` - Request was cancelled
- `BAD_CERTIFICATE` - SSL certificate validation failed
- `UNKNOWN` - Other network errors

### ServerFailure
Occurs when the server returns an error:
- HTTP 4xx errors (client errors)
- HTTP 5xx errors (server errors)
- Prometheus API errors (invalid query, etc.)

**Codes:**
- HTTP status code (e.g., "400", "500", "503")
- Prometheus error type (e.g., "bad_data", "timeout")

### ParsingFailure
Occurs when the response cannot be parsed:
- Invalid JSON
- Unexpected response structure
- Type conversion errors

## Usage in Repositories

The `PrometheusApiClient` is designed to be used within repository implementations:

```dart
class MetricsRepository implements IMetricsRepository {
  final PrometheusApiClient _apiClient;
  
  MetricsRepository(this._apiClient);
  
  @override
  Future<Either<Failure, double>> getCpuUsage(
    String serverUrl,
    String instance,
  ) async {
    final query = '''
      100 - (avg by (instance) (
        rate(node_cpu_seconds_total{mode="idle",instance="$instance"}[5m])
      ) * 100)
    ''';
    
    final result = await _apiClient.query(serverUrl, query);
    
    return result.fold(
      (failure) => Left(failure),
      (response) {
        final value = response.data?.result.first.instantValue;
        if (value != null) {
          return Right(value);
        } else {
          return Left(ParsingFailure('No CPU data available'));
        }
      },
    );
  }
}
```

## Testing

The `PrometheusApiClient` is fully tested with:
- Unit tests for all methods
- Mock Dio client for isolated testing
- Error handling tests for all failure scenarios
- Edge case tests (empty results, invalid data, etc.)

See `test/features/metrics/data/datasources/prometheus_api_client_test.dart` for examples.

## Common PromQL Queries

Here are some common queries you might use with the API client:

### CPU Usage
```promql
100 - (avg by (instance) (rate(node_cpu_seconds_total{mode="idle",instance="<instance>"}[5m])) * 100)
```

### RAM Usage
```promql
100 * (1 - (node_memory_MemAvailable_bytes{instance="<instance>"} / node_memory_MemTotal_bytes{instance="<instance>"}))
```

### Disk Usage
```promql
100 * (1 - (node_filesystem_avail_bytes{instance="<instance>",mountpoint="/"} / node_filesystem_size_bytes{instance="<instance>",mountpoint="/"}))
```

### Swap Usage
```promql
100 * (1 - (node_memory_SwapFree_bytes{instance="<instance>"} / node_memory_SwapTotal_bytes{instance="<instance>"}))
```

### System Uptime
```promql
node_time_seconds{instance="<instance>"} - node_boot_time_seconds{instance="<instance>"}
```

## Requirements Satisfied

This implementation satisfies the following requirements from the design document:

- **3.3** - API client can automatically get list of available hosts from Prometheus
- **8.1** - Uses Prometheus HTTP API for getting metrics
- **8.2** - Uses PromQL queries for data retrieval
- **8.3** - Parses JSON responses and extracts metric values and host information
- **8.4** - Handles Prometheus server errors and returns understandable messages
- **8.5** - Supports request timeout of 10 seconds
- **8.6** - Returns connection error when network is unavailable

## Next Steps

After implementing the `PrometheusApiClient`, the next steps are:
1. Implement `MetricsRepository` that uses this client
2. Create `PromQLBuilder` helper class for building queries
3. Add caching layer for metrics data
4. Implement use cases for getting metrics
