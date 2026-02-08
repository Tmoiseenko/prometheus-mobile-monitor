import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/entities/prometheus_server.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/repositories/i_server_repository.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/providers/server_provider.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/providers/server_state.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/screens/server_list_screen.dart';

import 'server_list_screen_test.mocks.dart';

@GenerateMocks([IServerRepository])

void main() {
  group('ServerListScreen Widget Tests', () {
    late MockIServerRepository mockRepository;

    setUp(() {
      mockRepository = MockIServerRepository();
    });

    // Helper to create widget with provider overrides
    Widget createWidgetUnderTest(ServerState state) {
      return ProviderScope(
        overrides: [
          serverProvider.overrideWith((ref) => MockServerNotifier(state, mockRepository)),
        ],
        child: const MaterialApp(
          home: ServerListScreen(),
        ),
      );
    }

    testWidgets('displays loading indicator when state is ServerLoading', (tester) async {
      await tester.pumpWidget(createWidgetUnderTest(const ServerLoading()));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Серверы Prometheus'), findsOneWidget);
    });

    testWidgets('displays empty state when no servers are available', (tester) async {
      await tester.pumpWidget(createWidgetUnderTest(const ServerLoaded(servers: [])));

      expect(find.text('Нет серверов'), findsOneWidget);
      expect(find.text('Добавьте сервер Prometheus для начала мониторинга'), findsOneWidget);
      expect(find.byIcon(Icons.dns_outlined), findsOneWidget);
      expect(find.text('Добавить сервер'), findsOneWidget);
    });

    testWidgets('displays list of servers when servers are loaded', (tester) async {
      final servers = [
        const PrometheusServer(
          id: '1',
          url: 'http://localhost:9090',
          name: 'Test Server 1',
          isAvailable: true,
          lastChecked: null,
        ),
        const PrometheusServer(
          id: '2',
          url: 'http://localhost:9091',
          name: 'Test Server 2',
          isAvailable: false,
          lastChecked: null,
        ),
      ];

      await tester.pumpWidget(createWidgetUnderTest(ServerLoaded(servers: servers)));

      expect(find.text('Test Server 1'), findsOneWidget);
      expect(find.text('Test Server 2'), findsOneWidget);
      expect(find.text('http://localhost:9090'), findsOneWidget);
      expect(find.text('http://localhost:9091'), findsOneWidget);
      expect(find.text('Доступен'), findsOneWidget);
      expect(find.text('Недоступен'), findsOneWidget);
    });

    testWidgets('displays server availability status correctly', (tester) async {
      final servers = [
        const PrometheusServer(
          id: '1',
          url: 'http://localhost:9090',
          name: 'Available Server',
          isAvailable: true,
          lastChecked: null,
        ),
        const PrometheusServer(
          id: '2',
          url: 'http://localhost:9091',
          name: 'Unavailable Server',
          isAvailable: false,
          lastChecked: null,
        ),
      ];

      await tester.pumpWidget(createWidgetUnderTest(ServerLoaded(servers: servers)));

      // Check for availability indicators
      expect(find.byIcon(Icons.check), findsOneWidget);
      expect(find.byIcon(Icons.close), findsOneWidget);
      expect(find.text('Доступен'), findsOneWidget);
      expect(find.text('Недоступен'), findsOneWidget);
    });

    testWidgets('displays edit and delete buttons for each server', (tester) async {
      final servers = [
        const PrometheusServer(
          id: '1',
          url: 'http://localhost:9090',
          name: 'Test Server',
          isAvailable: true,
          lastChecked: null,
        ),
      ];

      await tester.pumpWidget(createWidgetUnderTest(ServerLoaded(servers: servers)));

      expect(find.byIcon(Icons.edit), findsOneWidget);
      expect(find.byIcon(Icons.delete), findsOneWidget);
    });

    testWidgets('displays floating action button to add server', (tester) async {
      await tester.pumpWidget(createWidgetUnderTest(const ServerLoaded(servers: [])));

      expect(find.byType(FloatingActionButton), findsOneWidget);
      expect(find.byIcon(Icons.add), findsNWidgets(2)); // One in FAB, one in empty state button
    });

    testWidgets('displays refresh button in app bar', (tester) async {
      await tester.pumpWidget(createWidgetUnderTest(const ServerLoaded(servers: [])));

      expect(find.byIcon(Icons.refresh), findsOneWidget);
    });

    testWidgets('shows delete confirmation dialog when delete button is tapped', (tester) async {
      final servers = [
        const PrometheusServer(
          id: '1',
          url: 'http://localhost:9090',
          name: 'Test Server',
          isAvailable: true,
          lastChecked: null,
        ),
      ];

      await tester.pumpWidget(createWidgetUnderTest(ServerLoaded(servers: servers)));

      // Tap delete button
      await tester.tap(find.byIcon(Icons.delete));
      await tester.pumpAndSettle();

      // Check dialog appears
      expect(find.text('Удалить сервер?'), findsOneWidget);
      expect(find.text('Вы уверены, что хотите удалить сервер "Test Server"?'), findsOneWidget);
      expect(find.text('Отмена'), findsOneWidget);
      expect(find.text('Удалить'), findsOneWidget);
    });

    testWidgets('displays error state with error message', (tester) async {
      const errorState = ServerError(
        NetworkFailure('Connection failed'),
      );

      await tester.pumpWidget(createWidgetUnderTest(errorState));

      expect(find.text('Ошибка'), findsOneWidget);
      expect(find.text('Connection failed'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(find.text('Повторить'), findsOneWidget);
    });

    testWidgets('displays error state with retry button', (tester) async {
      const errorState = ServerError(
        NetworkFailure('Connection failed'),
      );

      await tester.pumpWidget(createWidgetUnderTest(errorState));

      // The retry button exists with the text
      expect(find.text('Повторить'), findsOneWidget);
    });

    testWidgets('displays saved servers option when error state has servers', (tester) async {
      final servers = [
        const PrometheusServer(
          id: '1',
          url: 'http://localhost:9090',
          name: 'Test Server',
          isAvailable: true,
          lastChecked: null,
        ),
      ];

      final errorState = ServerError(
        const NetworkFailure('Connection failed'),
        servers: servers,
      );

      await tester.pumpWidget(createWidgetUnderTest(errorState));

      expect(find.text('Показать сохраненные серверы'), findsOneWidget);
    });

    testWidgets('displays last checked time for servers', (tester) async {
      final lastChecked = DateTime.now().subtract(const Duration(minutes: 5));
      final servers = [
        PrometheusServer(
          id: '1',
          url: 'http://localhost:9090',
          name: 'Test Server',
          isAvailable: true,
          lastChecked: lastChecked,
        ),
      ];

      await tester.pumpWidget(createWidgetUnderTest(ServerLoaded(servers: servers)));

      expect(find.textContaining('Проверено:'), findsOneWidget);
      expect(find.textContaining('мин назад'), findsOneWidget);
    });
  });
}

/// Mock ServerNotifier for testing
class MockServerNotifier extends ServerNotifier {
  final ServerState _initialState;

  MockServerNotifier(this._initialState, super._serverRepository) {
    state = _initialState;
  }

  @override
  Future<void> loadServers() async {
    // Do nothing in tests
  }

  @override
  void selectServer(String serverId) {
    // Do nothing in tests
  }

  @override
  Future<void> deleteServer(String serverId) async {
    // Do nothing in tests
  }

  @override
  void resetError() {
    // Do nothing in tests
  }
}
