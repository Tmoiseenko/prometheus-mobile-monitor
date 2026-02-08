import 'package:dartz/dartz.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/entities/prometheus_server.dart';

/// Repository interface for managing Prometheus servers
/// Defines the contract for server CRUD operations and availability checks
abstract class IServerRepository {
  /// Get all servers from storage
  /// Returns Either<Failure, List<PrometheusServer>>
  Future<Either<Failure, List<PrometheusServer>>> getServers();

  /// Add a new server
  /// Generates a unique ID for the server
  /// Checks server availability before saving
  /// 
  /// [url] - The Prometheus server URL
  /// [name] - A friendly name for the server
  /// 
  /// Returns Either<Failure, PrometheusServer>
  Future<Either<Failure, PrometheusServer>> addServer(String url, String name);

  /// Update an existing server
  /// 
  /// [server] - The server to update
  /// 
  /// Returns Either<Failure, void>
  Future<Either<Failure, void>> updateServer(PrometheusServer server);

  /// Delete a server by ID
  /// 
  /// [serverId] - The ID of the server to delete
  /// 
  /// Returns Either<Failure, void>
  Future<Either<Failure, void>> deleteServer(String serverId);

  /// Check if a server is available/reachable
  /// 
  /// [url] - The Prometheus server URL to check
  /// 
  /// Returns Either<Failure, bool> - true if server is available
  Future<Either<Failure, bool>> checkServerAvailability(String url);
}
