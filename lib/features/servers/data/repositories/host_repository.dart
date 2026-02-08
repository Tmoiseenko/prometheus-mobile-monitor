import 'package:dartz/dartz.dart';
import 'package:uuid/uuid.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/core/storage/local_storage_service.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/datasources/prometheus_api_client.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/host_model.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/entities/host.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/repositories/i_host_repository.dart';

/// Implementation of IHostRepository
/// Manages hosts using LocalStorageService for persistence
/// and PrometheusApiClient for fetching hosts from Prometheus
class HostRepository implements IHostRepository {
  final LocalStorageService _storageService;
  final PrometheusApiClient _apiClient;
  final Uuid _uuid;

  HostRepository({
    required LocalStorageService storageService,
    required PrometheusApiClient apiClient,
    Uuid? uuid,
  })  : _storageService = storageService,
        _apiClient = apiClient,
        _uuid = uuid ?? const Uuid();

  @override
  Future<Either<Failure, List<Host>>> getHostsForServer(String serverId) async {
    try {
      final hosts = _storageService.getHostsForServer(serverId);
      // Convert models to entities
      return Right(hosts.cast<Host>());
    } catch (e) {
      return Left(
        CacheFailure(
          'Failed to get hosts from storage: ${e.toString()}',
          originalError: e,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, List<Host>>> fetchHostsFromPrometheus(
    String serverUrl,
  ) async {
    try {
      // Fetch targets from Prometheus API
      final targetsResult = await _apiClient.getTargets(serverUrl);

      return targetsResult.fold(
        (failure) => Left(failure),
        (targets) {
          // Parse targets and convert to Host entities
          final hosts = <Host>[];

          for (final target in targets) {
            try {
              // Extract labels from target
              final labels = target['labels'] as Map<String, dynamic>?;
              if (labels == null) continue;

              // Extract instance (required field)
              final instance = labels['instance'] as String?;
              if (instance == null || instance.isEmpty) continue;

              // Extract job name for the host name
              final job = labels['job'] as String? ?? 'unknown';

              // Generate a unique ID for this host
              final hostId = _uuid.v4();

              // Note: serverId will need to be set by the caller
              // For now, we use an empty string as a placeholder
              final host = HostModel(
                id: hostId,
                serverId: '', // Will be set by the caller
                name: job,
                instance: instance,
                labels: labels.map(
                  (key, value) => MapEntry(key, value.toString()),
                ),
              );

              hosts.add(host);
            } catch (e) {
              // Skip this target if parsing fails
              continue;
            }
          }

          return Right(hosts);
        },
      );
    } catch (e) {
      return Left(
        ParsingFailure(
          'Failed to parse hosts from Prometheus: ${e.toString()}',
          originalError: e,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, Host>> addHost(
    String serverId,
    String name,
    String instance,
  ) async {
    try {
      // Validate inputs
      if (serverId.isEmpty) {
        return const Left(
          ValidationFailure('Server ID cannot be empty'),
        );
      }

      if (name.isEmpty) {
        return const Left(
          ValidationFailure('Host name cannot be empty'),
        );
      }

      if (instance.isEmpty) {
        return const Left(
          ValidationFailure('Instance cannot be empty'),
        );
      }

      // Generate unique ID
      final id = _uuid.v4();

      // Create host model
      final host = HostModel(
        id: id,
        serverId: serverId,
        name: name,
        instance: instance,
        labels: {
          'instance': instance,
          'job': name,
        },
      );

      // Save to storage
      await _storageService.saveHost(host);

      return Right(host);
    } catch (e) {
      return Left(
        CacheFailure(
          'Failed to add host: ${e.toString()}',
          originalError: e,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, void>> deleteHost(String hostId) async {
    try {
      // Check if this is the active host
      final activeHostId = _storageService.getActiveHostId();
      if (activeHostId == hostId) {
        // Clear active host if we're deleting it
        await _storageService.clearActiveHostId();
      }

      // Delete the host
      await _storageService.deleteHost(hostId);

      return const Right(null);
    } catch (e) {
      return Left(
        CacheFailure(
          'Failed to delete host: ${e.toString()}',
          originalError: e,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, Host?>> getActiveHost() async {
    try {
      final activeHostId = _storageService.getActiveHostId();

      if (activeHostId == null) {
        return const Right(null);
      }

      final host = _storageService.getHost(activeHostId);

      return Right(host);
    } catch (e) {
      return Left(
        CacheFailure(
          'Failed to get active host: ${e.toString()}',
          originalError: e,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, void>> setActiveHost(String hostId) async {
    try {
      // Verify the host exists
      final host = _storageService.getHost(hostId);

      if (host == null) {
        return Left(
          ValidationFailure('Host with ID $hostId not found'),
        );
      }

      // Save as active host
      await _storageService.saveActiveHostId(hostId);

      return const Right(null);
    } catch (e) {
      return Left(
        CacheFailure(
          'Failed to set active host: ${e.toString()}',
          originalError: e,
        ),
      );
    }
  }
}
