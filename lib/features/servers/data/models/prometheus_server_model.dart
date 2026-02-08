import 'package:hive/hive.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/entities/prometheus_server.dart';

part 'prometheus_server_model.g.dart';

/// PrometheusServer model for data layer with JSON serialization and Hive support
@HiveType(typeId: 0)
class PrometheusServerModel extends PrometheusServer {
  @HiveField(0)
  @override
  final String id;

  @HiveField(1)
  @override
  final String url;

  @HiveField(2)
  @override
  final String name;

  @HiveField(3)
  @override
  final bool isAvailable;

  @HiveField(4)
  @override
  final DateTime? lastChecked;

  const PrometheusServerModel({
    required this.id,
    required this.url,
    required this.name,
    required this.isAvailable,
    this.lastChecked,
  }) : super(
          id: id,
          url: url,
          name: name,
          isAvailable: isAvailable,
          lastChecked: lastChecked,
        );

  /// Create PrometheusServerModel from JSON
  factory PrometheusServerModel.fromJson(Map<String, dynamic> json) {
    return PrometheusServerModel(
      id: json['id'] as String,
      url: json['url'] as String,
      name: json['name'] as String,
      isAvailable: json['isAvailable'] as bool,
      lastChecked: json['lastChecked'] != null
          ? DateTime.parse(json['lastChecked'] as String)
          : null,
    );
  }

  /// Convert PrometheusServerModel to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'url': url,
      'name': name,
      'isAvailable': isAvailable,
      'lastChecked': lastChecked?.toIso8601String(),
    };
  }

  /// Create PrometheusServerModel from PrometheusServer entity
  factory PrometheusServerModel.fromEntity(PrometheusServer server) {
    return PrometheusServerModel(
      id: server.id,
      url: server.url,
      name: server.name,
      isAvailable: server.isAvailable,
      lastChecked: server.lastChecked,
    );
  }

  /// Create a copy with updated fields
  PrometheusServerModel copyWith({
    String? id,
    String? url,
    String? name,
    bool? isAvailable,
    DateTime? lastChecked,
  }) {
    return PrometheusServerModel(
      id: id ?? this.id,
      url: url ?? this.url,
      name: name ?? this.name,
      isAvailable: isAvailable ?? this.isAvailable,
      lastChecked: lastChecked ?? this.lastChecked,
    );
  }
}
