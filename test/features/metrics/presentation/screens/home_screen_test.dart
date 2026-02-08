import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/features/metrics/domain/entities/metric.dart';
import 'package:prometheus_mobile_monitor/features/metrics/domain/entities/metric_snapshot.dart';
import 'package:prometheus_mobile_monitor/features/metrics/domain/entities/time_series_data.dart';
import 'package:prometheus_mobile_monitor/features/metrics/domain/repositories/i_metrics_repository.dart';
import 'package:prometheus_mobile_monitor/features/metrics/presentation/providers/metrics_provider.dart';
import 'package:prometheus_mobile_monitor/features/metrics/presentation/providers/metrics_state.dart';
import 'package:prometheus_mobile_monitor/features/metrics/presentation/screens/home_screen.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/entities/host.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/entities/prometheus_server.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/repositories/i_host_repository.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/repositories/i_server_repository.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/providers/host_provider.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/providers/host_state.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/providers/server_provider.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/providers/server_state.dart';

/// Widget tests for HomeScreen
/// 
/// Validates: Requirements 4.1, 4.2, 4.3
void main() {
  group('HomeScreen', () {
    // Test data
    final testServer = PrometheusServer(
      id: 'server-1',
      url: 'http://localhost:9090',
      name: 'Test Server',
      isAvailable: true,
      lastChecked: DateTime.now(),
    );

    final testHost = Host(
      id: 'host-1',
      serverId: 'server-1',
      name: 'Test Host',
      instance: 'localhost:9100',
      labels: {},
    );

    final testSnapshot = MetricSnapshot(
      cpuUsage: 45.5,
      ramUsage: 60.2,
      swapUsage: 10.0,
      diskUsage: 75.8,
      cpuCount: 8,
      totalRamGB: 16.0,
      totalDiskGB: 500.0,
      totalSwapGB: 8.0,
      uptime: const Duration(days: 5, hours: 3, minutes: 25),
      timestamp: DateTime.now(),
    );

    testWidgets('displays "Нет серверов" prompt when no servers exist',
        (WidgetTester tester) async {
      // Arrange - Create providers with no servers state
      // Validates: Requirements 4.1
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            serverProvider.overrideWith((ref) => MockServerNotifier(
                  const ServerLoaded(servers: []),
                )),
            hostProvider.overrideWith((ref) => MockHostNotifier(
                  const HostLoaded(hosts: []),
                )),
            metricsProvider.overrideWith((ref) => MockMetricsNotifier(
                  const MetricsInitial(),
                )),
          ],
          child: const MaterialApp(
            home: HomeScreen(),
          ),
        ),
      );

      // Act
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Нет серверов'), findsOneWidget);
      expect(find.text('Добавьте сервер Prometheus для начала мониторинга'),
          findsOneWidget);
      expect(find.text('Добавить сервер'), findsOneWidget);
      expect(find.byIcon(Icons.dns_outlined), findsOneWidget);
    });

    testWidgets('displays "Хост не выбран" prompt when server exists but no host selected',
        (WidgetTester tester) async {
      // Arrange - Create providers with server but no active host
      // Validates: Requirements 4.2
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            serverProvider.overrideWith((ref) => MockServerNotifier(
                  ServerLoaded(servers: [testServer]),
                )),
            hostProvider.overrideWith((ref) => MockHostNotifier(
                  const HostLoaded(hosts: [], activeHost: null),
                )),
            metricsProvider.overrideWith((ref) => MockMetricsNotifier(
                  const MetricsNoHost(),
                )),
          ],
          child: const MaterialApp(
            home: HomeScreen(),
          ),
        ),
      );

      // Act
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Хост не выбран'), findsOneWidget);
      expect(find.text('Выберите хост для мониторинга метрик'),
          findsOneWidget);
      expect(find.text('Выбрать хост'), findsOneWidget);
      expect(find.byIcon(Icons.computer_outlined), findsOneWidget);
    });

    testWidgets('displays metrics dashboard when host is selected and metrics are loaded',
        (WidgetTester tester) async {
      // Arrange - Create providers with server, host, and metrics
      // Validates: Requirements 4.3
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            serverProvider.overrideWith((ref) => MockServerNotifier(
                  ServerLoaded(servers: [testServer]),
                )),
            hostProvider.overrideWith((ref) => MockHostNotifier(
                  HostLoaded(hosts: [testHost], activeHost: testHost),
                )),
            metricsProvider.overrideWith((ref) => MockMetricsNotifier(
                  MetricsLoaded(
                    snapshot: testSnapshot,
                    lastUpdated: DateTime.now(),
                  ),
                )),
          ],
          child: const MaterialApp(
            home: HomeScreen(),
          ),
        ),
      );

      // Act
      await tester.pumpAndSettle();

      // Assert
      // Check that host header is displayed
      expect(find.text('Test Host'), findsOneWidget);
      expect(find.text('Test Server'), findsOneWidget);
      expect(find.byIcon(Icons.computer), findsOneWidget);

      // Check that metrics dashboard sections are displayed
      expect(find.text('Использование ресурсов'), findsOneWidget);
      expect(find.text('Информация о системе'), findsOneWidget);

      // Check that gauge widgets are displayed
      expect(find.text('Загрузка CPU'), findsOneWidget);
      expect(find.text('Загрузка RAM'), findsOneWidget);
      expect(find.text('Загрузка Swap'), findsOneWidget);
      expect(find.text('Загрузка диска'), findsOneWidget);
    });

    testWidgets('displays loading indicator when metrics are loading',
        (WidgetTester tester) async {
      // Arrange
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            serverProvider.overrideWith((ref) => MockServerNotifier(
                  ServerLoaded(servers: [testServer]),
                )),
            hostProvider.overrideWith((ref) => MockHostNotifier(
                  HostLoaded(hosts: [testHost], activeHost: testHost),
                )),
            metricsProvider.overrideWith((ref) => MockMetricsNotifier(
                  const MetricsLoading(),
                )),
          ],
          child: const MaterialApp(
            home: HomeScreen(),
          ),
        ),
      );

      // Act
      await tester.pump();

      // Assert
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('displays error message when metrics fail to load',
        (WidgetTester tester) async {
      // Arrange
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            serverProvider.overrideWith((ref) => MockServerNotifier(
                  ServerLoaded(servers: [testServer]),
                )),
            hostProvider.overrideWith((ref) => MockHostNotifier(
                  HostLoaded(hosts: [testHost], activeHost: testHost),
                )),
            metricsProvider.overrideWith((ref) => MockMetricsNotifier(
                  const MetricsError(
                    failure: NetworkFailure('Connection failed'),
                  ),
                )),
          ],
          child: const MaterialApp(
            home: HomeScreen(),
          ),
        ),
      );

      // Act
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Ошибка загрузки метрик'), findsOneWidget);
      expect(find.text('Connection failed'), findsOneWidget);
      expect(find.text('Повторить'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });

    testWidgets('displays last updated timestamp when metrics are loaded',
        (WidgetTester tester) async {
      // Arrange
      final now = DateTime.now();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            serverProvider.overrideWith((ref) => MockServerNotifier(
                  ServerLoaded(servers: [testServer]),
                )),
            hostProvider.overrideWith((ref) => MockHostNotifier(
                  HostLoaded(hosts: [testHost], activeHost: testHost),
                )),
            metricsProvider.overrideWith((ref) => MockMetricsNotifier(
                  MetricsLoaded(
                    snapshot: testSnapshot,
                    lastUpdated: now,
                  ),
                )),
          ],
          child: const MaterialApp(
            home: HomeScreen(),
          ),
        ),
      );

      // Act
      await tester.pumpAndSettle();

      // Assert
      expect(find.textContaining('Обновлено:'), findsOneWidget);
    });

    testWidgets('displays settings button in app bar',
        (WidgetTester tester) async {
      // Arrange
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            serverProvider.overrideWith((ref) => MockServerNotifier(
                  const ServerLoaded(servers: []),
                )),
            hostProvider.overrideWith((ref) => MockHostNotifier(
                  const HostLoaded(hosts: []),
                )),
            metricsProvider.overrideWith((ref) => MockMetricsNotifier(
                  const MetricsInitial(),
                )),
          ],
          child: const MaterialApp(
            home: HomeScreen(),
          ),
        ),
      );

      // Act
      await tester.pumpAndSettle();

      // Assert
      expect(find.byIcon(Icons.settings), findsOneWidget);
      expect(find.text('Prometheus Monitor'), findsOneWidget);
    });

    testWidgets('displays host switch button when host is selected',
        (WidgetTester tester) async {
      // Arrange
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            serverProvider.overrideWith((ref) => MockServerNotifier(
                  ServerLoaded(servers: [testServer]),
                )),
            hostProvider.overrideWith((ref) => MockHostNotifier(
                  HostLoaded(hosts: [testHost], activeHost: testHost),
                )),
            metricsProvider.overrideWith((ref) => MockMetricsNotifier(
                  MetricsLoaded(
                    snapshot: testSnapshot,
                    lastUpdated: DateTime.now(),
                  ),
                )),
          ],
          child: const MaterialApp(
            home: HomeScreen(),
          ),
        ),
      );

      // Act
      await tester.pumpAndSettle();

      // Assert
      expect(find.byIcon(Icons.swap_horiz), findsOneWidget);
    });

    testWidgets('displays error with last snapshot when available',
        (WidgetTester tester) async {
      // Arrange
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            serverProvider.overrideWith((ref) => MockServerNotifier(
                  ServerLoaded(servers: [testServer]),
                )),
            hostProvider.overrideWith((ref) => MockHostNotifier(
                  HostLoaded(hosts: [testHost], activeHost: testHost),
                )),
            metricsProvider.overrideWith((ref) => MockMetricsNotifier(
                  MetricsError(
                    failure: const NetworkFailure('Update failed'),
                    lastSnapshot: testSnapshot,
                    lastUpdated: DateTime.now(),
                  ),
                )),
          ],
          child: const MaterialApp(
            home: HomeScreen(),
          ),
        ),
      );

      // Act
      await tester.pumpAndSettle();

      // Assert
      // Error message should be displayed
      expect(find.textContaining('Ошибка обновления:'), findsOneWidget);
      expect(find.text('Update failed'), findsOneWidget);

      // But metrics dashboard should still be visible with last snapshot
      expect(find.text('Использование ресурсов'), findsOneWidget);
      expect(find.text('Загрузка CPU'), findsOneWidget);
    });
  });
}

/// Mock ServerNotifier for testing
class MockServerNotifier extends ServerNotifier {
  final ServerState _state;

  MockServerNotifier(this._state)
      : super(_MockServerRepository()) {
    state = _state;
  }
}

/// Mock HostNotifier for testing
class MockHostNotifier extends HostNotifier {
  final HostState _state;

  MockHostNotifier(this._state)
      : super(_MockHostRepository()) {
    state = _state;
  }
}

/// Mock MetricsNotifier for testing
class MockMetricsNotifier extends MetricsNotifier {
  final MetricsState _state;

  MockMetricsNotifier(this._state)
      : super(_MockMetricsRepository()) {
    state = _state;
  }
}

/// Mock repositories for testing
class _MockServerRepository implements IServerRepository {
  @override
  Future<Either<Failure, PrometheusServer>> addServer(String url, String name) {
    throw UnimplementedError();
  }

  @override
  Future<Either<Failure, bool>> checkServerAvailability(String url) {
    throw UnimplementedError();
  }

  @override
  Future<Either<Failure, void>> deleteServer(String serverId) {
    throw UnimplementedError();
  }

  @override
  Future<Either<Failure, List<PrometheusServer>>> getServers() {
    throw UnimplementedError();
  }

  @override
  Future<Either<Failure, void>> updateServer(PrometheusServer server) {
    throw UnimplementedError();
  }
}

class _MockHostRepository implements IHostRepository {
  @override
  Future<Either<Failure, Host>> addHost(String serverId, String name, String instance) {
    throw UnimplementedError();
  }

  @override
  Future<Either<Failure, void>> deleteHost(String hostId) {
    throw UnimplementedError();
  }

  @override
  Future<Either<Failure, List<Host>>> fetchHostsFromPrometheus(String serverUrl) {
    throw UnimplementedError();
  }

  @override
  Future<Either<Failure, Host?>> getActiveHost() {
    throw UnimplementedError();
  }

  @override
  Future<Either<Failure, List<Host>>> getHostsForServer(String serverId) {
    throw UnimplementedError();
  }

  @override
  Future<Either<Failure, void>> setActiveHost(String hostId) {
    throw UnimplementedError();
  }
}

class _MockMetricsRepository implements IMetricsRepository {
  @override
  Future<Either<Failure, MetricSnapshot>> getCurrentMetrics(String serverUrl, String instance) {
    throw UnimplementedError();
  }

  @override
  Future<Either<Failure, TimeSeriesData>> getTimeSeriesData(
    String serverUrl,
    String instance,
    String metricName,
    Duration period,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<Either<Failure, Metric>> queryMetric(String serverUrl, String promQL) {
    throw UnimplementedError();
  }
}
