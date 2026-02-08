import 'package:equatable/equatable.dart';

/// Metric entity representing a single metric value from Prometheus
class Metric extends Equatable {
  final String name;
  final double value;
  final DateTime timestamp;
  final Map<String, String> labels;

  const Metric({
    required this.name,
    required this.value,
    required this.timestamp,
    required this.labels,
  });

  @override
  List<Object?> get props => [name, value, timestamp, labels];
}
