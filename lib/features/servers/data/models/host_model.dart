import 'package:hive/hive.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/entities/host.dart';

part 'host_model.g.dart';

/// Host model for data layer with JSON serialization and Hive support
@HiveType(typeId: 1)
class HostModel extends Host {
  @HiveField(0)
  @override
  final String id;

  @HiveField(1)
  @override
  final String serverId;

  @HiveField(2)
  @override
  final String name;

  @HiveField(3)
  @override
  final String instance;

  @HiveField(4)
  @override
  final Map<String, String> labels;

  const HostModel({
    required this.id,
    required this.serverId,
    required this.name,
    required this.instance,
    required this.labels,
  }) : super(
          id: id,
          serverId: serverId,
          name: name,
          instance: instance,
          labels: labels,
        );

  /// Create HostModel from JSON
  factory HostModel.fromJson(Map<String, dynamic> json) {
    return HostModel(
      id: json['id'] as String,
      serverId: json['serverId'] as String,
      name: json['name'] as String,
      instance: json['instance'] as String,
      labels: Map<String, String>.from(json['labels'] as Map),
    );
  }

  /// Convert HostModel to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'serverId': serverId,
      'name': name,
      'instance': instance,
      'labels': labels,
    };
  }

  /// Create HostModel from Host entity
  factory HostModel.fromEntity(Host host) {
    return HostModel(
      id: host.id,
      serverId: host.serverId,
      name: host.name,
      instance: host.instance,
      labels: host.labels,
    );
  }

  /// Create a copy with updated fields
  HostModel copyWith({
    String? id,
    String? serverId,
    String? name,
    String? instance,
    Map<String, String>? labels,
  }) {
    return HostModel(
      id: id ?? this.id,
      serverId: serverId ?? this.serverId,
      name: name ?? this.name,
      instance: instance ?? this.instance,
      labels: labels ?? this.labels,
    );
  }
}
