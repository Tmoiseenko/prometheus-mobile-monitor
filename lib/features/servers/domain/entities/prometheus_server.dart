import 'package:equatable/equatable.dart';

/// PrometheusServer entity representing a Prometheus server instance
class PrometheusServer extends Equatable {
  final String id;
  final String url;
  final String name;
  final bool isAvailable;
  final DateTime? lastChecked;

  const PrometheusServer({
    required this.id,
    required this.url,
    required this.name,
    required this.isAvailable,
    this.lastChecked,
  });

  PrometheusServer copyWith({
    String? id,
    String? url,
    String? name,
    bool? isAvailable,
    DateTime? lastChecked,
  }) {
    return PrometheusServer(
      id: id ?? this.id,
      url: url ?? this.url,
      name: name ?? this.name,
      isAvailable: isAvailable ?? this.isAvailable,
      lastChecked: lastChecked ?? this.lastChecked,
    );
  }

  @override
  List<Object?> get props => [id, url, name, isAvailable, lastChecked];
}
