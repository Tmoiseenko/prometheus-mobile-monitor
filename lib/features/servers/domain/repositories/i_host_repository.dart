import 'package:dartz/dartz.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/entities/host.dart';

/// Repository interface for managing hosts
/// Defines the contract for host CRUD operations and fetching hosts from Prometheus
abstract class IHostRepository {
  /// Get all hosts for a specific server from local storage
  /// 
  /// [serverId] - The ID of the server
  /// 
  /// Returns Either<Failure, List<Host>>
  Future<Either<Failure, List<Host>>> getHostsForServer(String serverId);

  /// Fetch hosts from Prometheus server's targets API
  /// This retrieves the list of monitored targets from Prometheus
  /// 
  /// [serverUrl] - The Prometheus server URL
  /// 
  /// Returns Either<Failure, List<Host>>
  Future<Either<Failure, List<Host>>> fetchHostsFromPrometheus(String serverUrl);

  /// Add a new host manually
  /// Generates a unique ID for the host
  /// 
  /// [serverId] - The ID of the server this host belongs to
  /// [name] - A friendly name for the host
  /// [instance] - The instance identifier (e.g., "localhost:9100")
  /// 
  /// Returns Either<Failure, Host>
  Future<Either<Failure, Host>> addHost(
    String serverId,
    String name,
    String instance,
  );

  /// Delete a host by ID
  /// 
  /// [hostId] - The ID of the host to delete
  /// 
  /// Returns Either<Failure, void>
  Future<Either<Failure, void>> deleteHost(String hostId);

  /// Get the currently active host
  /// Returns the host that the user is currently monitoring
  /// 
  /// Returns Either<Failure, Host?> - null if no active host is set
  Future<Either<Failure, Host?>> getActiveHost();

  /// Set the active host
  /// This marks a host as the one currently being monitored
  /// 
  /// [hostId] - The ID of the host to set as active
  /// 
  /// Returns Either<Failure, void>
  Future<Either<Failure, void>> setActiveHost(String hostId);
}
