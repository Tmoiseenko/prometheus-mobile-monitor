import 'package:equatable/equatable.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/features/metrics/domain/entities/metric_snapshot.dart';

/// Base class for metrics state
abstract class MetricsState extends Equatable {
  const MetricsState();

  @override
  List<Object?> get props => [];
}

/// Initial state before any metrics are loaded
class MetricsInitial extends MetricsState {
  const MetricsInitial();
}

/// State when metrics are being loaded
class MetricsLoading extends MetricsState {
  const MetricsLoading();
}

/// State when metrics are successfully loaded
class MetricsLoaded extends MetricsState {
  final MetricSnapshot snapshot;
  final DateTime lastUpdated;

  const MetricsLoaded({
    required this.snapshot,
    required this.lastUpdated,
  });

  @override
  List<Object?> get props => [snapshot, lastUpdated];

  MetricsLoaded copyWith({
    MetricSnapshot? snapshot,
    DateTime? lastUpdated,
  }) {
    return MetricsLoaded(
      snapshot: snapshot ?? this.snapshot,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}

/// State when there's an error loading metrics
class MetricsError extends MetricsState {
  final Failure failure;
  final MetricSnapshot? lastSnapshot;
  final DateTime? lastUpdated;

  const MetricsError({
    required this.failure,
    this.lastSnapshot,
    this.lastUpdated,
  });

  @override
  List<Object?> get props => [failure, lastSnapshot, lastUpdated];
}

/// State when no host is selected
class MetricsNoHost extends MetricsState {
  const MetricsNoHost();
}
