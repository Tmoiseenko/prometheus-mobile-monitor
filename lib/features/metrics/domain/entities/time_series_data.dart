import 'package:equatable/equatable.dart';

/// DataPoint representing a single point in a time series
class DataPoint extends Equatable {
  final DateTime timestamp;
  final double value;

  const DataPoint({
    required this.timestamp,
    required this.value,
  });

  @override
  List<Object?> get props => [timestamp, value];
}

/// TimeSeriesData entity representing a time series of metric values
class TimeSeriesData extends Equatable {
  final String metricName;
  final List<DataPoint> points;

  const TimeSeriesData({
    required this.metricName,
    required this.points,
  });

  @override
  List<Object?> get props => [metricName, points];
}
