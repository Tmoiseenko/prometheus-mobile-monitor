import 'package:dartz/dartz.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/features/metrics/domain/entities/metric.dart';
import 'package:prometheus_mobile_monitor/features/metrics/domain/entities/metric_snapshot.dart';
import 'package:prometheus_mobile_monitor/features/metrics/domain/entities/time_series_data.dart';

/// Repository interface for metrics operations
/// 
/// Defines the contract for fetching metrics data from Prometheus servers.
/// Implementations should handle data fetching, caching, and error handling.
abstract class IMetricsRepository {
  /// Gets current metrics snapshot for a specific host
  /// 
  /// Fetches all current metric values (CPU, RAM, Swap, Disk usage and system info)
  /// for the specified instance and returns them as a MetricSnapshot.
  /// 
  /// [serverUrl] - Base URL of the Prometheus server (e.g., "http://localhost:9090")
  /// [instance] - The instance identifier (e.g., "localhost:9100")
  /// 
  /// Returns `Either<Failure, MetricSnapshot>`:
  /// - `Left(Failure)` if any error occurs (network, server, parsing)
  /// - `Right(MetricSnapshot)` with all current metric values
  Future<Either<Failure, MetricSnapshot>> getCurrentMetrics(
    String serverUrl,
    String instance,
  );

  /// Gets time series data for a specific metric over a time period
  /// 
  /// Fetches historical data points for a single metric over the specified period.
  /// 
  /// [serverUrl] - Base URL of the Prometheus server
  /// [instance] - The instance identifier
  /// [metricName] - Name of the metric (e.g., "cpu_usage", "ram_usage")
  /// [period] - Time period to fetch data for (e.g., Duration(hours: 1))
  /// 
  /// Returns `Either<Failure, TimeSeriesData>`:
  /// - `Left(Failure)` if any error occurs
  /// - `Right(TimeSeriesData)` with list of data points
  Future<Either<Failure, TimeSeriesData>> getTimeSeriesData(
    String serverUrl,
    String instance,
    String metricName,
    Duration period,
  );

  /// Queries a specific metric using a custom PromQL query
  /// 
  /// Executes a custom PromQL query and returns the result as a Metric entity.
  /// This is a lower-level method for custom queries not covered by other methods.
  /// 
  /// [serverUrl] - Base URL of the Prometheus server
  /// [promQL] - The PromQL query string
  /// 
  /// Returns `Either<Failure, Metric>`:
  /// - `Left(Failure)` if any error occurs
  /// - `Right(Metric)` with the query result
  Future<Either<Failure, Metric>> queryMetric(
    String serverUrl,
    String promQL,
  );
}
