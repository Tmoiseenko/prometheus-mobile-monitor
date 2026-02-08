import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/core/utils/logger.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/repositories/host_repository.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/entities/host.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/repositories/i_host_repository.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/providers/host_state.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/providers/server_provider.dart';

/// StateNotifier for managing host state
class HostNotifier extends StateNotifier<HostState> {
  final IHostRepository _hostRepository;

  HostNotifier(this._hostRepository) : super(const HostInitial());

  /// Load hosts for a specific server
  /// Validates: Requirements 10.4, 10.7
  Future<void> loadHostsForServer(String serverId) async {
    state = const HostLoading();

    try {
      // Get hosts from storage
      final hostsResult = await _hostRepository.getHostsForServer(serverId);

      await hostsResult.fold(
        (failure) async {
          AppLogger.error(
            'Failed to load hosts for server',
            error: failure,
            tag: 'HostProvider',
          );
          state = HostError(failure);
        },
        (hosts) async {
          // Get active host
          final activeHostResult = await _hostRepository.getActiveHost();

          activeHostResult.fold(
            (failure) {
              // If we can't get active host, just show hosts without active
              state = HostLoaded(hosts: hosts);
            },
            (activeHost) {
              // Filter active host to only show if it belongs to this server
              final filteredActiveHost = activeHost != null &&
                      activeHost.serverId == serverId
                  ? activeHost
                  : null;

              state = HostLoaded(
                hosts: hosts,
                activeHost: filteredActiveHost,
              );
            },
          );
        },
      );
    } catch (error, stackTrace) {
      AppLogger.critical(
        'Critical error loading hosts',
        error: error,
        stackTrace: stackTrace,
        tag: 'HostProvider',
        context: {'serverId': serverId},
      );
      state = HostError(
        UnexpectedFailure(
          message: 'Непредвиденная ошибка при загрузке хостов',
          originalError: error,
        ),
      );
    }
  }

  /// Fetch hosts from Prometheus API and save them
  Future<void> fetchHostsFromPrometheus(
    String serverUrl,
    String serverId,
  ) async {
    state = const HostLoading();

    final result = await _hostRepository.fetchHostsFromPrometheus(serverUrl);

    await result.fold(
      (failure) async {
        // Try to keep existing hosts if available
        final currentHosts = _getCurrentHosts();
        final currentActiveHost = _getCurrentActiveHost();
        state = HostError(
          failure,
          hosts: currentHosts,
          activeHost: currentActiveHost,
        );
      },
      (fetchedHosts) async {
        // Update serverId for all fetched hosts and save them
        for (final host in fetchedHosts) {
          // Create a new host with the correct serverId
          await _hostRepository.addHost(
            serverId,
            host.name,
            host.instance,
          );
        }

        // Reload hosts to get the saved versions
        await loadHostsForServer(serverId);
      },
    );
  }

  /// Add a host manually
  Future<void> addHost(String serverId, String name, String instance) async {
    state = const HostLoading();

    final result = await _hostRepository.addHost(serverId, name, instance);

    result.fold(
      (failure) {
        final currentHosts = _getCurrentHosts();
        final currentActiveHost = _getCurrentActiveHost();
        state = HostError(
          failure,
          hosts: currentHosts,
          activeHost: currentActiveHost,
        );
      },
      (newHost) async {
        // Reload hosts to get updated list
        await loadHostsForServer(serverId);
      },
    );
  }

  /// Delete a host
  Future<void> deleteHost(String hostId, String serverId) async {
    state = const HostLoading();

    final result = await _hostRepository.deleteHost(hostId);

    result.fold(
      (failure) {
        final currentHosts = _getCurrentHosts();
        final currentActiveHost = _getCurrentActiveHost();
        state = HostError(
          failure,
          hosts: currentHosts,
          activeHost: currentActiveHost,
        );
      },
      (_) async {
        // Reload hosts to get updated list
        await loadHostsForServer(serverId);
      },
    );
  }

  /// Set the active host
  Future<void> setActiveHost(String hostId, String serverId) async {
    // Don't show loading for this operation to avoid UI flicker
    final result = await _hostRepository.setActiveHost(hostId);

    result.fold(
      (failure) {
        final currentHosts = _getCurrentHosts();
        final currentActiveHost = _getCurrentActiveHost();
        state = HostError(
          failure,
          hosts: currentHosts,
          activeHost: currentActiveHost,
        );
      },
      (_) async {
        // Reload hosts to update active host
        await loadHostsForServer(serverId);
      },
    );
  }

  /// Get the active host
  Future<Host?> getActiveHost() async {
    final result = await _hostRepository.getActiveHost();

    return result.fold(
      (failure) => null,
      (host) => host,
    );
  }

  /// Clear active host selection
  Future<void> clearActiveHost(String serverId) async {
    if (state is HostLoaded) {
      final currentState = state as HostLoaded;
      final activeHostId = currentState.activeHost?.id;

      if (activeHostId != null) {
        // Delete the active host setting (but not the host itself)
        // We'll need to add a method to just clear the active host
        // For now, we'll just update the state
        state = currentState.copyWith(clearActiveHost: true);
      }
    }
  }

  /// Reset error state
  void resetError() {
    if (state is HostError) {
      final errorState = state as HostError;
      if (errorState.hosts != null) {
        state = HostLoaded(
          hosts: errorState.hosts!,
          activeHost: errorState.activeHost,
        );
      } else {
        state = const HostInitial();
      }
    }
  }

  /// Helper to get current hosts from state
  List<Host>? _getCurrentHosts() {
    if (state is HostLoaded) {
      return (state as HostLoaded).hosts;
    } else if (state is HostError) {
      return (state as HostError).hosts;
    }
    return null;
  }

  /// Helper to get current active host from state
  Host? _getCurrentActiveHost() {
    if (state is HostLoaded) {
      return (state as HostLoaded).activeHost;
    } else if (state is HostError) {
      return (state as HostError).activeHost;
    }
    return null;
  }
}

/// Provider for HostRepository
final hostRepositoryProvider = Provider<IHostRepository>((ref) {
  final storageService = ref.watch(localStorageServiceProvider);
  final apiClient = ref.watch(prometheusApiClientProvider);
  return HostRepository(
    storageService: storageService,
    apiClient: apiClient,
  );
});

/// Provider for HostNotifier
final hostProvider = StateNotifierProvider<HostNotifier, HostState>((ref) {
  final hostRepository = ref.watch(hostRepositoryProvider);
  return HostNotifier(hostRepository);
});
