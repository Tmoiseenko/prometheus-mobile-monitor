import 'package:equatable/equatable.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/entities/host.dart';

/// Host management state
abstract class HostState extends Equatable {
  const HostState();

  @override
  List<Object?> get props => [];
}

/// Initial state - no hosts loaded yet
class HostInitial extends HostState {
  const HostInitial();
}

/// Loading state - fetching or updating hosts
class HostLoading extends HostState {
  const HostLoading();
}

/// Loaded state - hosts are available
class HostLoaded extends HostState {
  final List<Host> hosts;
  final Host? activeHost;

  const HostLoaded({
    required this.hosts,
    this.activeHost,
  });

  @override
  List<Object?> get props => [hosts, activeHost];

  HostLoaded copyWith({
    List<Host>? hosts,
    Host? activeHost,
    bool clearActiveHost = false,
  }) {
    return HostLoaded(
      hosts: hosts ?? this.hosts,
      activeHost: clearActiveHost ? null : (activeHost ?? this.activeHost),
    );
  }
}

/// Error state - operation failed
class HostError extends HostState {
  final Failure failure;
  final List<Host>? hosts; // Keep hosts if available
  final Host? activeHost; // Keep active host if available

  const HostError(this.failure, {this.hosts, this.activeHost});

  @override
  List<Object?> get props => [failure, hosts, activeHost];
}
