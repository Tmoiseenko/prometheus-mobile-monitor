import 'package:dartz/dartz.dart';
import 'package:uuid/uuid.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/core/storage/local_storage_service.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/datasources/prometheus_api_client.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/prometheus_server_model.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/entities/prometheus_server.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/repositories/i_server_repository.dart';

/// Implementation of IServerRepository
/// Manages Prometheus servers using LocalStorageService for persistence
/// and PrometheusApiClient for availability checks
class ServerRepository implements IServerRepository {
  final LocalStorageService _storageService;
  final PrometheusApiClient _apiClient;
  final Uuid _uuid;

  ServerRepository({
    required LocalStorageService storageService,
    required PrometheusApiClient apiClient,
    Uuid? uuid,
  })  : _storageService = storageService,
        _apiClient = apiClient,
        _uuid = uuid ?? const Uuid();

  @override
  Future<Either<Failure, List<PrometheusServer>>> getServers() async {
    try {
      final servers = _storageService.getServers();
      // Convert models to entities
      return Right(servers.cast<PrometheusServer>());
    } catch (e) {
      return Left(
        CacheFailure(
          'Failed to get servers from storage: ${e.toString()}',
          originalError: e,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, PrometheusServer>> addServer(
    String url,
    String name,
  ) async {
    try {
      // Validate URL format
      if (!_isValidUrl(url)) {
        return const Left(
          ValidationFailure('Invalid URL format. URL must start with http:// or https://'),
        );
      }

      // Generate unique ID
      final id = _uuid.v4();

      // Check server availability
      final availabilityResult = await checkServerAvailability(url);
      
      bool isAvailable = false;
      // If availability check succeeds, use the result
      // If it fails, we still allow saving the server but mark it as unavailable
      availabilityResult.fold(
        (failure) => isAvailable = false,
        (available) => isAvailable = available,
      );

      // Create server model
      final server = PrometheusServerModel(
        id: id,
        url: url,
        name: name,
        isAvailable: isAvailable,
        lastChecked: DateTime.now(),
      );

      // Save to storage
      await _storageService.saveServer(server);

      return Right(server);
    } catch (e) {
      return Left(
        CacheFailure(
          'Failed to add server: ${e.toString()}',
          originalError: e,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, void>> updateServer(PrometheusServer server) async {
    try {
      // Validate URL format
      if (!_isValidUrl(server.url)) {
        return const Left(
          ValidationFailure('Invalid URL format. URL must start with http:// or https://'),
        );
      }

      // Convert entity to model
      final serverModel = PrometheusServerModel.fromEntity(server);

      // Save to storage
      await _storageService.saveServer(serverModel);

      return const Right(null);
    } catch (e) {
      return Left(
        CacheFailure(
          'Failed to update server: ${e.toString()}',
          originalError: e,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, void>> deleteServer(String serverId) async {
    try {
      await _storageService.deleteServer(serverId);
      return const Right(null);
    } catch (e) {
      return Left(
        CacheFailure(
          'Failed to delete server: ${e.toString()}',
          originalError: e,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, bool>> checkServerAvailability(String url) async {
    try {
      // Validate URL format first
      if (!_isValidUrl(url)) {
        return const Left(
          ValidationFailure('Invalid URL format. URL must start with http:// or https://'),
        );
      }

      // Use PrometheusApiClient to check health
      return await _apiClient.checkHealth(url);
    } catch (e) {
      return Left(
        NetworkFailure(
          'Failed to check server availability: ${e.toString()}',
          originalError: e,
        ),
      );
    }
  }

  /// Validates if a string is a valid HTTP/HTTPS URL
  bool _isValidUrl(String url) {
    try {
      // Reject URLs with whitespace characters
      if (url.trim() != url || url.contains(' ') || url.contains('\t') || url.contains('\n')) {
        return false;
      }
      
      final uri = Uri.parse(url);
      return uri.hasScheme && 
             (uri.scheme == 'http' || uri.scheme == 'https') &&
             uri.hasAuthority &&
             uri.authority.isNotEmpty;
    } catch (e) {
      return false;
    }
  }
}
