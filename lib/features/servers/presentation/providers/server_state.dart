import 'package:equatable/equatable.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/entities/prometheus_server.dart';

/// Server management state
abstract class ServerState extends Equatable {
  const ServerState();

  @override
  List<Object?> get props => [];
}

/// Initial state - no servers loaded yet
class ServerInitial extends ServerState {
  const ServerInitial();
}

/// Loading state - fetching or updating servers
class ServerLoading extends ServerState {
  const ServerLoading();
}

/// Loaded state - servers are available
class ServerLoaded extends ServerState {
  final List<PrometheusServer> servers;
  final PrometheusServer? selectedServer;

  const ServerLoaded({
    required this.servers,
    this.selectedServer,
  });

  @override
  List<Object?> get props => [servers, selectedServer];

  ServerLoaded copyWith({
    List<PrometheusServer>? servers,
    PrometheusServer? selectedServer,
    bool clearSelection = false,
  }) {
    return ServerLoaded(
      servers: servers ?? this.servers,
      selectedServer: clearSelection ? null : (selectedServer ?? this.selectedServer),
    );
  }
}

/// Error state - operation failed
class ServerError extends ServerState {
  final Failure failure;
  final List<PrometheusServer>? servers; // Keep servers if available

  const ServerError(this.failure, {this.servers});

  @override
  List<Object?> get props => [failure, servers];
}
