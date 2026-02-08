import 'package:equatable/equatable.dart';

/// Host entity representing a monitored host/server
class Host extends Equatable {
  final String id;
  final String serverId;
  final String name;
  final String instance;
  final Map<String, String> labels;

  const Host({
    required this.id,
    required this.serverId,
    required this.name,
    required this.instance,
    required this.labels,
  });

  @override
  List<Object?> get props => [id, serverId, name, instance, labels];
}
