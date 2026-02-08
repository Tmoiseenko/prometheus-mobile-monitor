import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/core/utils/logger.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/repositories/metrics_repository.dart';
import 'package:prometheus_mobile_monitor/features/metrics/domain/repositories/i_metrics_repository.dart';
import 'package:prometheus_mobile_monitor/features/metrics/presentation/providers/metrics_state.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/entities/host.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/providers/server_provider.dart';

/// StateNotifier for managing metrics state
/// 
/// Manages loading and caching of metrics, handles loading/loaded/error states.
/// Validates: Requirements 5.5, 10.1, 10.5
class MetricsNotifier extends StateNotifier<MetricsState> {
  final IMetricsRepository _metricsRepository;
  Timer? _refreshTimer;

  MetricsNotifier(this._metricsRepository) : super(const MetricsInitial());

  /// Load metrics for a specific host
  /// 
  /// Fetches current metrics snapshot from Prometheus and updates state.
  /// Validates: Requirements 5.5, 10.1, 10.4, 10.7
  Future<void> loadMetrics(String serverUrl, String instance) async {
    print('MetricsNotifier: loadMetrics called with serverUrl=$serverUrl, instance=$instance');
    
    // Show loading state
    state = const MetricsLoading();
    print('MetricsNotifier: State set to MetricsLoading');

    try {
      print('MetricsNotifier: Calling repository.getCurrentMetrics...');
      final result = await _metricsRepository.getCurrentMetrics(
        serverUrl,
        instance,
      );
      print('MetricsNotifier: Repository call completed');

      result.fold(
        (failure) {
          // Log error
          print('MetricsNotifier: Failed to load metrics: ${failure.message}');
          AppLogger.error(
            'Failed to load metrics for $instance',
            error: failure,
            tag: 'MetricsProvider',
          );
          
          // Keep last snapshot if available
          final lastSnapshot = _getLastSnapshot();
          final lastUpdated = _getLastUpdated();
          
          state = MetricsError(
            failure: failure,
            lastSnapshot: lastSnapshot,
            lastUpdated: lastUpdated,
          );
          print('MetricsNotifier: State set to MetricsError');
        },
        (snapshot) {
          // Update state with new snapshot and timestamp
          // Validates: Requirements 10.5
          print('MetricsNotifier: Metrics loaded successfully');
          state = MetricsLoaded(
            snapshot: snapshot,
            lastUpdated: DateTime.now(),
          );
          print('MetricsNotifier: State set to MetricsLoaded');
        },
      );
    } catch (error, stackTrace) {
      // Log critical error
      // Validates: Requirements 10.7
      print('MetricsNotifier: Critical error: $error');
      print('MetricsNotifier: Stack trace: $stackTrace');
      AppLogger.critical(
        'Critical error loading metrics',
        error: error,
        stackTrace: stackTrace,
        tag: 'MetricsProvider',
        context: {
          'serverUrl': serverUrl,
          'instance': instance,
        },
      );
      
      // Keep last snapshot if available
      final lastSnapshot = _getLastSnapshot();
      final lastUpdated = _getLastUpdated();
      
      state = MetricsError(
        failure: UnexpectedFailure(
          message: 'Непредвиденная ошибка при загрузке метрик',
          originalError: error,
        ),
        lastSnapshot: lastSnapshot,
        lastUpdated: lastUpdated,
      );
      print('MetricsNotifier: State set to MetricsError (critical)');
    }
  }

  /// Refresh metrics for the current host
  /// 
  /// Reloads metrics without showing loading state to avoid UI flicker.
  /// Validates: Requirements 5.5, 10.6, 10.4, 10.7
  Future<void> refreshMetrics(String serverUrl, String instance) async {
    try {
      final result = await _metricsRepository.getCurrentMetrics(
        serverUrl,
        instance,
      );

      result.fold(
        (failure) {
          // Log error
          AppLogger.error(
            'Failed to refresh metrics for $instance',
            error: failure,
            tag: 'MetricsProvider',
          );
          
          // Keep current state but show error
          final lastSnapshot = _getLastSnapshot();
          final lastUpdated = _getLastUpdated();
          
          state = MetricsError(
            failure: failure,
            lastSnapshot: lastSnapshot,
            lastUpdated: lastUpdated,
          );
        },
        (snapshot) {
          // Update state with new snapshot and timestamp
          state = MetricsLoaded(
            snapshot: snapshot,
            lastUpdated: DateTime.now(),
          );
        },
      );
    } catch (error, stackTrace) {
      // Log critical error
      // Validates: Requirements 10.7
      AppLogger.critical(
        'Critical error refreshing metrics',
        error: error,
        stackTrace: stackTrace,
        tag: 'MetricsProvider',
        context: {
          'serverUrl': serverUrl,
          'instance': instance,
        },
      );
      
      // Keep current state but show error
      final lastSnapshot = _getLastSnapshot();
      final lastUpdated = _getLastUpdated();
      
      state = MetricsError(
        failure: UnexpectedFailure(
          message: 'Непредвиденная ошибка при обновлении метрик',
          originalError: error,
        ),
        lastSnapshot: lastSnapshot,
        lastUpdated: lastUpdated,
      );
    }
  }

  /// Start automatic refresh of metrics
  /// 
  /// Refreshes metrics every 30 seconds automatically.
  /// Validates: Requirements 5.5
  void startAutoRefresh(String serverUrl, String instance) {
    stopAutoRefresh();
    
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => refreshMetrics(serverUrl, instance),
    );
  }

  /// Stop automatic refresh of metrics
  void stopAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  /// Clear metrics state (when no host is selected)
  void clearMetrics() {
    stopAutoRefresh();
    state = const MetricsNoHost();
  }

  /// Reset error state
  void resetError() {
    if (state is MetricsError) {
      final errorState = state as MetricsError;
      if (errorState.lastSnapshot != null && errorState.lastUpdated != null) {
        state = MetricsLoaded(
          snapshot: errorState.lastSnapshot!,
          lastUpdated: errorState.lastUpdated!,
        );
      } else {
        state = const MetricsInitial();
      }
    }
  }

  /// Helper to get last snapshot from state
  dynamic _getLastSnapshot() {
    if (state is MetricsLoaded) {
      return (state as MetricsLoaded).snapshot;
    } else if (state is MetricsError) {
      return (state as MetricsError).lastSnapshot;
    }
    return null;
  }

  /// Helper to get last updated timestamp from state
  DateTime? _getLastUpdated() {
    if (state is MetricsLoaded) {
      return (state as MetricsLoaded).lastUpdated;
    } else if (state is MetricsError) {
      return (state as MetricsError).lastUpdated;
    }
    return null;
  }

  @override
  void dispose() {
    stopAutoRefresh();
    super.dispose();
  }
}

/// Provider for MetricsRepository
final metricsRepositoryProvider = Provider<IMetricsRepository>((ref) {
  final storageService = ref.watch(localStorageServiceProvider);
  final apiClient = ref.watch(prometheusApiClientProvider);
  return MetricsRepository(
    storageService: storageService,
    apiClient: apiClient,
  );
});

/// Provider for MetricsNotifier
final metricsProvider = StateNotifierProvider<MetricsNotifier, MetricsState>((ref) {
  final metricsRepository = ref.watch(metricsRepositoryProvider);
  return MetricsNotifier(metricsRepository);
});
