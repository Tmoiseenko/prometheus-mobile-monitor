import 'package:dartz/dartz.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/core/storage/local_storage_service.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/datasources/prometheus_api_client.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/utils/promql_builder.dart';
import 'package:prometheus_mobile_monitor/features/metrics/domain/entities/metric.dart';
import 'package:prometheus_mobile_monitor/features/metrics/domain/entities/metric_snapshot.dart';
import 'package:prometheus_mobile_monitor/features/metrics/domain/entities/time_series_data.dart';
import 'package:prometheus_mobile_monitor/features/metrics/domain/repositories/i_metrics_repository.dart';

/// Implementation of IMetricsRepository
/// 
/// Handles fetching metrics from Prometheus API, caching results,
/// and converting responses to domain entities.
class MetricsRepository implements IMetricsRepository {
  final PrometheusApiClient _apiClient;
  final LocalStorageService _storageService;

  MetricsRepository({
    required PrometheusApiClient apiClient,
    required LocalStorageService storageService,
  })  : _apiClient = apiClient,
        _storageService = storageService;

  @override
  Future<Either<Failure, MetricSnapshot>> getCurrentMetrics(
    String serverUrl,
    String instance,
  ) async {
    try {
      // Check cache first
      final cacheKey = _buildCacheKey(serverUrl, instance, 'snapshot');
      final cachedData = _storageService.getCachedMetrics(cacheKey);
      
      if (cachedData != null) {
        try {
          return Right(_metricSnapshotFromCache(cachedData));
        } catch (e) {
          // Cache data is corrupted, continue to fetch fresh data
        }
      }

      // Fetch all metrics in parallel
      final results = await Future.wait([
        _fetchMetricValue(serverUrl, PromQLBuilder.buildCpuUsageQuery(instance)),
        _fetchMetricValue(serverUrl, PromQLBuilder.buildRamUsageQuery(instance)),
        _fetchMetricValue(serverUrl, PromQLBuilder.buildSwapUsageQuery(instance)),
        _fetchMetricValue(serverUrl, PromQLBuilder.buildDiskUsageQuery(instance)),
        _fetchMetricValue(serverUrl, PromQLBuilder.buildCpuCountQuery(instance)),
        _fetchMetricValue(serverUrl, PromQLBuilder.buildTotalRamQuery(instance)),
        _fetchMetricValue(serverUrl, PromQLBuilder.buildTotalDiskQuery(instance)),
        _fetchMetricValue(serverUrl, PromQLBuilder.buildTotalSwapQuery(instance)),
        _fetchMetricValue(serverUrl, PromQLBuilder.buildUptimeQuery(instance)),
      ]);

      // Check if any query failed
      for (final result in results) {
        if (result.isLeft()) {
          return result.fold(
            (failure) => Left(failure),
            (_) => Left(const ServerFailure('Unexpected error')),
          );
        }
      }

      // Extract values
      final cpuUsage = results[0].getOrElse(() => 0.0);
      final ramUsage = results[1].getOrElse(() => 0.0);
      final swapUsage = results[2].getOrElse(() => 0.0);
      final diskUsage = results[3].getOrElse(() => 0.0);
      final cpuCount = results[4].getOrElse(() => 0.0).toInt();
      final totalRamGB = results[5].getOrElse(() => 0.0);
      final totalDiskGB = results[6].getOrElse(() => 0.0);
      final totalSwapGB = results[7].getOrElse(() => 0.0);
      final uptimeSeconds = results[8].getOrElse(() => 0.0);

      final snapshot = MetricSnapshot(
        cpuUsage: cpuUsage,
        ramUsage: ramUsage,
        swapUsage: swapUsage,
        diskUsage: diskUsage,
        cpuCount: cpuCount,
        totalRamGB: totalRamGB,
        totalDiskGB: totalDiskGB,
        totalSwapGB: totalSwapGB,
        uptime: Duration(seconds: uptimeSeconds.toInt()),
        timestamp: DateTime.now(),
      );

      // Cache the result
      await _cacheMetricSnapshot(cacheKey, snapshot);

      return Right(snapshot);
    } catch (e) {
      return Left(
        NetworkFailure(
          'Failed to get current metrics: ${e.toString()}',
          originalError: e,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, TimeSeriesData>> getTimeSeriesData(
    String serverUrl,
    String instance,
    String metricName,
    Duration period,
  ) async {
    try {
      // Build the appropriate PromQL query based on metric name
      final promQL = _buildPromQLForMetric(metricName, instance);
      
      if (promQL == null) {
        return Left(
          ValidationFailure('Unknown metric name: $metricName'),
        );
      }

      // Calculate time range
      final end = DateTime.now();
      final start = end.subtract(period);
      
      // Determine appropriate step based on period
      final step = _calculateStep(period);

      // Execute range query
      final result = await _apiClient.queryRange(
        serverUrl,
        promQL,
        start: start,
        end: end,
        step: step,
      );

      return result.fold(
        (failure) => Left(failure),
        (response) {
          try {
            // Parse the response and extract time series data
            if (response.data == null || response.data!.result.isEmpty) {
              return Right(
                TimeSeriesData(
                  metricName: metricName,
                  points: [],
                ),
              );
            }

            final firstResult = response.data!.result.first;
            final values = firstResult.values;

            if (values == null || values.isEmpty) {
              return Right(
                TimeSeriesData(
                  metricName: metricName,
                  points: [],
                ),
              );
            }

            // Convert to DataPoint list
            final points = values.map((valueArray) {
              final timestamp = (valueArray[0] as num).toDouble();
              final value = double.parse(valueArray[1].toString());
              
              return DataPoint(
                timestamp: DateTime.fromMillisecondsSinceEpoch(
                  (timestamp * 1000).toInt(),
                ),
                value: value,
              );
            }).toList();

            return Right(
              TimeSeriesData(
                metricName: metricName,
                points: points,
              ),
            );
          } catch (e) {
            return Left(
              ParsingFailure(
                'Failed to parse time series data: ${e.toString()}',
                originalError: e,
              ),
            );
          }
        },
      );
    } catch (e) {
      return Left(
        NetworkFailure(
          'Failed to get time series data: ${e.toString()}',
          originalError: e,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, Metric>> queryMetric(
    String serverUrl,
    String promQL,
  ) async {
    try {
      final result = await _apiClient.query(serverUrl, promQL);

      return result.fold(
        (failure) => Left(failure),
        (response) {
          try {
            // Parse the response and extract metric value
            if (response.data == null || response.data!.result.isEmpty) {
              return Left(
                const ServerFailure('No data returned from query'),
              );
            }

            final firstResult = response.data!.result.first;
            final value = firstResult.value;

            if (value == null || value.isEmpty || value.length < 2) {
              return Left(
                const ParsingFailure('Invalid value format in response'),
              );
            }

            final timestamp = (value[0] as num).toDouble();
            final metricValue = double.parse(value[1].toString());

            return Right(
              Metric(
                name: promQL, // Use query as name
                value: metricValue,
                timestamp: DateTime.fromMillisecondsSinceEpoch(
                  (timestamp * 1000).toInt(),
                ),
                labels: firstResult.metric,
              ),
            );
          } catch (e) {
            return Left(
              ParsingFailure(
                'Failed to parse metric: ${e.toString()}',
                originalError: e,
              ),
            );
          }
        },
      );
    } catch (e) {
      return Left(
        NetworkFailure(
          'Failed to query metric: ${e.toString()}',
          originalError: e,
        ),
      );
    }
  }

  // ==================== Private Helper Methods ====================

  /// Fetches a single metric value from Prometheus
  Future<Either<Failure, double>> _fetchMetricValue(
    String serverUrl,
    String promQL,
  ) async {
    final result = await _apiClient.query(serverUrl, promQL);

    return result.fold(
      (failure) => Left(failure),
      (response) {
        try {
          if (response.data == null || response.data!.result.isEmpty) {
            // No data available, return 0.0 as default
            return const Right(0.0);
          }

          final firstResult = response.data!.result.first;
          final value = firstResult.value;

          if (value == null || value.isEmpty || value.length < 2) {
            return const Right(0.0);
          }

          final metricValue = double.parse(value[1].toString());
          return Right(metricValue);
        } catch (e) {
          return Left(
            ParsingFailure(
              'Failed to parse metric value: ${e.toString()}',
              originalError: e,
            ),
          );
        }
      },
    );
  }

  /// Builds a cache key for metrics data
  String _buildCacheKey(String serverUrl, String instance, String metricName) {
    // Sanitize serverUrl to remove protocol and special characters
    final sanitizedUrl = serverUrl
        .replaceAll('http://', '')
        .replaceAll('https://', '')
        .replaceAll(':', '_')
        .replaceAll('/', '_');
    
    final sanitizedInstance = instance
        .replaceAll(':', '_')
        .replaceAll('/', '_');
    
    return '${sanitizedUrl}_${sanitizedInstance}_$metricName';
  }

  /// Caches a metric snapshot
  Future<void> _cacheMetricSnapshot(
    String cacheKey,
    MetricSnapshot snapshot,
  ) async {
    try {
      final data = {
        'cpuUsage': snapshot.cpuUsage,
        'ramUsage': snapshot.ramUsage,
        'swapUsage': snapshot.swapUsage,
        'diskUsage': snapshot.diskUsage,
        'cpuCount': snapshot.cpuCount,
        'totalRamGB': snapshot.totalRamGB,
        'totalDiskGB': snapshot.totalDiskGB,
        'totalSwapGB': snapshot.totalSwapGB,
        'uptimeSeconds': snapshot.uptime.inSeconds,
        'timestamp': snapshot.timestamp.toIso8601String(),
      };

      await _storageService.cacheMetrics(cacheKey, data);
    } catch (e) {
      // Silently fail cache operations - they're not critical
    }
  }

  /// Reconstructs a MetricSnapshot from cached data
  MetricSnapshot _metricSnapshotFromCache(Map<String, dynamic> data) {
    return MetricSnapshot(
      cpuUsage: (data['cpuUsage'] as num).toDouble(),
      ramUsage: (data['ramUsage'] as num).toDouble(),
      swapUsage: (data['swapUsage'] as num).toDouble(),
      diskUsage: (data['diskUsage'] as num).toDouble(),
      cpuCount: data['cpuCount'] as int,
      totalRamGB: (data['totalRamGB'] as num).toDouble(),
      totalDiskGB: (data['totalDiskGB'] as num).toDouble(),
      totalSwapGB: (data['totalSwapGB'] as num).toDouble(),
      uptime: Duration(seconds: data['uptimeSeconds'] as int),
      timestamp: DateTime.parse(data['timestamp'] as String),
    );
  }

  /// Builds the appropriate PromQL query for a given metric name
  String? _buildPromQLForMetric(String metricName, String instance) {
    switch (metricName.toLowerCase()) {
      case 'cpu_usage':
      case 'cpu':
        return PromQLBuilder.buildCpuUsageQuery(instance);
      case 'ram_usage':
      case 'ram':
      case 'memory':
        return PromQLBuilder.buildRamUsageQuery(instance);
      case 'swap_usage':
      case 'swap':
        return PromQLBuilder.buildSwapUsageQuery(instance);
      case 'disk_usage':
      case 'disk':
        return PromQLBuilder.buildDiskUsageQuery(instance);
      default:
        return null;
    }
  }

  /// Calculates an appropriate step value based on the time period
  /// 
  /// Returns a step string suitable for Prometheus range queries.
  /// Shorter periods use smaller steps for more granular data.
  String _calculateStep(Duration period) {
    if (period.inHours <= 1) {
      return '15s'; // 15 second intervals for 1 hour
    } else if (period.inHours <= 6) {
      return '1m'; // 1 minute intervals for 6 hours
    } else if (period.inHours <= 24) {
      return '5m'; // 5 minute intervals for 24 hours
    } else {
      return '15m'; // 15 minute intervals for longer periods
    }
  }
}
