import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/entities/host.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/entities/prometheus_server.dart';
import 'package:prometheus_mobile_monitor/features/servers/domain/repositories/i_host_repository.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/providers/host_provider.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/providers/host_state.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/screens/host_selection_screen.dart';

import 'host_selection_screen_test.mocks.dart';

@GenerateMocks([IHostRepository])
void main() {
  group('HostSelectionScreen Widget Tests', () {
    late MockIHostRepository mockRepository;
    late PrometheusServer testServer;

    setUp(() {
      mockRepository = MockIHostRepository();
      testServer = const PrometheusServer(
        id: 'server-1',
        url: 'http://37.252.19.115:9090',
        name: 'Test Server',
        isAvailable: true,
        lastChecked: null,
      );
    });

    // Helper to create widget with provider overrides
    Widget createWidgetUnderTest(HostState state) {
      return ProviderScope(
        overrides: [
          hostProvider.overrideWith((ref) => MockHostNotifier(state, mockRepository)),
        ],
        child: MaterialApp(
          home: HostSelectionScreen(server: testServer),
        ),
      );
    }

    testWidgets('displays loading indicator when state is HostLoading', (tester) async {
      await tester.pumpWidget(createWidgetUnderTest(const HostLoading()));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Хосты: Test Server'), findsOneWidget);
    });

    testWidgets('displays empty state when no hosts are available', (tester) async {
      await tester.pumpWidget(createWidgetUnderTest(const HostLoaded(hosts: [])));

      expect(find.text('Нет хостов'), findsOneWidget);
      expect(find.text('Получите список хостов из Prometheus или добавьте вручную'), findsOneWidget);
      expect(find.byIcon(Icons.computer_outlined), findsOneWidget);
      expect(find.text('Получить из Prometheus'), findsOneWidget);
      expect(find.text('Добавить вручную'), findsOneWidget);
    });

    testWidgets('displays list of hosts when hosts are loaded', (tester) async {
      final hosts = [
        const Host(
          id: '1',
          serverId: 'server-1',
          name: 'web-server-1',
          instance: 'localhost:9100',
          labels: {},
        ),
        const Host(
          id: '2',
          serverId: 'server-1',
          name: 'web-server-2',
          instance: 'localhost:9101',
          labels: {},
        ),
      ];

      await tester.pumpWidget(createWidgetUnderTest(HostLoaded(hosts: hosts)));

      expect(find.text('web-server-1'), findsOneWidget);
      expect(find.text('web-server-2'), findsOneWidget);
      expect(find.text('localhost:9100'), findsOneWidget);
      expect(find.text('localhost:9101'), findsOneWidget);
    });

    testWidgets('displays active host with special styling', (tester) async {
      final hosts = [
        const Host(
          id: '1',
          serverId: 'server-1',
          name: 'web-server-1',
          instance: 'localhost:9100',
          labels: {},
        ),
        const Host(
          id: '2',
          serverId: 'server-1',
          name: 'web-server-2',
          instance: 'localhost:9101',
          labels: {},
        ),
      ];

      final activeHost = hosts[0];

      await tester.pumpWidget(
        createWidgetUnderTest(HostLoaded(hosts: hosts, activeHost: activeHost)),
      );

      // Check for active host indicator
      expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
      expect(find.byIcon(Icons.radio_button_unchecked), findsOneWidget);
      expect(find.text('Активный'), findsOneWidget);
    });

    testWidgets('displays action buttons for fetching and adding hosts in empty state', (tester) async {
      await tester.pumpWidget(createWidgetUnderTest(const HostLoaded(hosts: [])));

      expect(find.text('Получить из Prometheus'), findsOneWidget);
      expect(find.text('Добавить вручную'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_download), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);
    });

    testWidgets('displays action buttons when hosts are loaded', (tester) async {
      final hosts = [
        const Host(
          id: '1',
          serverId: 'server-1',
          name: 'web-server-1',
          instance: 'localhost:9100',
          labels: {},
        ),
      ];

      await tester.pumpWidget(createWidgetUnderTest(HostLoaded(hosts: hosts)));

      expect(find.text('Получить из Prometheus'), findsOneWidget);
      expect(find.text('Добавить вручную'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_download), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);
    });

    testWidgets('displays delete button for each host', (tester) async {
      final hosts = [
        const Host(
          id: '1',
          serverId: 'server-1',
          name: 'web-server-1',
          instance: 'localhost:9100',
          labels: {},
        ),
      ];

      await tester.pumpWidget(createWidgetUnderTest(HostLoaded(hosts: hosts)));

      expect(find.byIcon(Icons.delete), findsOneWidget);
    });

    testWidgets('displays refresh button in app bar', (tester) async {
      await tester.pumpWidget(createWidgetUnderTest(const HostLoaded(hosts: [])));

      expect(find.byIcon(Icons.refresh), findsOneWidget);
    });

    testWidgets('shows delete confirmation dialog when delete button is tapped', (tester) async {
      final hosts = [
        const Host(
          id: '1',
          serverId: 'server-1',
          name: 'web-server-1',
          instance: 'localhost:9100',
          labels: {},
        ),
      ];

      await tester.pumpWidget(createWidgetUnderTest(HostLoaded(hosts: hosts)));

      // Tap delete button
      await tester.tap(find.byIcon(Icons.delete));
      await tester.pumpAndSettle();

      // Check dialog appears
      expect(find.text('Удалить хост?'), findsOneWidget);
      expect(find.text('Вы уверены, что хотите удалить хост "web-server-1"?'), findsOneWidget);
      expect(find.text('Отмена'), findsOneWidget);
      expect(find.text('Удалить'), findsOneWidget);
    });

    testWidgets('shows add host dialog when add button is tapped', (tester) async {
      await tester.pumpWidget(createWidgetUnderTest(const HostLoaded(hosts: [])));

      // Tap add button
      await tester.tap(find.text('Добавить вручную').first);
      await tester.pumpAndSettle();

      // Check dialog appears
      expect(find.text('Добавить хост'), findsOneWidget);
      expect(find.text('Имя хоста'), findsOneWidget);
      expect(find.text('Instance (адрес:порт)'), findsOneWidget);
      expect(find.text('Отмена'), findsOneWidget);
      expect(find.text('Добавить'), findsOneWidget);
    });

    testWidgets('validates host name in add dialog', (tester) async {
      await tester.pumpWidget(createWidgetUnderTest(const HostLoaded(hosts: [])));

      // Open add dialog
      await tester.tap(find.text('Добавить вручную').first);
      await tester.pumpAndSettle();

      // Try to submit without entering name
      await tester.tap(find.text('Добавить'));
      await tester.pumpAndSettle();

      // Check validation error
      expect(find.text('Введите имя хоста'), findsOneWidget);
    });

    testWidgets('validates instance format in add dialog', (tester) async {
      await tester.pumpWidget(createWidgetUnderTest(const HostLoaded(hosts: [])));

      // Open add dialog
      await tester.tap(find.text('Добавить вручную').first);
      await tester.pumpAndSettle();

      // Enter name but invalid instance
      await tester.enterText(find.byType(TextFormField).first, 'test-host');
      await tester.enterText(find.byType(TextFormField).last, 'invalid');
      await tester.tap(find.text('Добавить'));
      await tester.pumpAndSettle();

      // Check validation error
      expect(find.text('Instance должен быть в формате адрес:порт'), findsOneWidget);
    });

    testWidgets('displays error state with error message', (tester) async {
      const errorState = HostError(
        NetworkFailure('Connection failed'),
      );

      await tester.pumpWidget(createWidgetUnderTest(errorState));

      expect(find.text('Ошибка'), findsOneWidget);
      expect(find.text('Connection failed'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(find.text('Повторить'), findsOneWidget);
    });

    testWidgets('displays error state with retry button', (tester) async {
      const errorState = HostError(
        NetworkFailure('Connection failed'),
      );

      await tester.pumpWidget(createWidgetUnderTest(errorState));

      expect(find.text('Повторить'), findsOneWidget);
    });

    testWidgets('displays saved hosts option when error state has hosts', (tester) async {
      final hosts = [
        const Host(
          id: '1',
          serverId: 'server-1',
          name: 'web-server-1',
          instance: 'localhost:9100',
          labels: {},
        ),
      ];

      final errorState = HostError(
        const NetworkFailure('Connection failed'),
        hosts: hosts,
      );

      await tester.pumpWidget(createWidgetUnderTest(errorState));

      expect(find.text('Показать сохраненные хосты'), findsOneWidget);
    });

    testWidgets('can select a host by tapping on it', (tester) async {
      final hosts = [
        const Host(
          id: '1',
          serverId: 'server-1',
          name: 'web-server-1',
          instance: 'localhost:9100',
          labels: {},
        ),
        const Host(
          id: '2',
          serverId: 'server-1',
          name: 'web-server-2',
          instance: 'localhost:9101',
          labels: {},
        ),
      ];

      await tester.pumpWidget(createWidgetUnderTest(HostLoaded(hosts: hosts)));

      // Find the first host card
      final firstHostCard = find.ancestor(
        of: find.text('web-server-1'),
        matching: find.byType(ListTile),
      );

      expect(firstHostCard, findsOneWidget);

      // Tap on it (this would trigger setActiveHost in real scenario)
      await tester.tap(firstHostCard);
      await tester.pumpAndSettle();

      // The test just verifies the tap is possible
      // Actual state change would be tested in integration tests
    });

    testWidgets('displays multiple hosts correctly', (tester) async {
      final hosts = List.generate(
        5,
        (index) => Host(
          id: 'host-$index',
          serverId: 'server-1',
          name: 'web-server-$index',
          instance: 'localhost:910$index',
          labels: const {},
        ),
      );

      await tester.pumpWidget(createWidgetUnderTest(HostLoaded(hosts: hosts)));

      // Check all hosts are displayed
      for (int i = 0; i < 5; i++) {
        expect(find.text('web-server-$i'), findsOneWidget);
        expect(find.text('localhost:910$i'), findsOneWidget);
      }
    });

    testWidgets('shows only one active host at a time', (tester) async {
      final hosts = [
        const Host(
          id: '1',
          serverId: 'server-1',
          name: 'web-server-1',
          instance: 'localhost:9100',
          labels: {},
        ),
        const Host(
          id: '2',
          serverId: 'server-1',
          name: 'web-server-2',
          instance: 'localhost:9101',
          labels: {},
        ),
      ];

      await tester.pumpWidget(
        createWidgetUnderTest(HostLoaded(hosts: hosts, activeHost: hosts[0])),
      );

      // Only one host should be marked as active
      expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
      expect(find.byIcon(Icons.radio_button_unchecked), findsOneWidget);
      expect(find.text('Активный'), findsOneWidget);
    });
  });
}

/// Mock HostNotifier for testing
class MockHostNotifier extends HostNotifier {
  final HostState _initialState;

  MockHostNotifier(this._initialState, super._hostRepository) {
    state = _initialState;
  }

  @override
  Future<void> loadHostsForServer(String serverId) async {
    // Do nothing in tests
  }

  @override
  Future<void> fetchHostsFromPrometheus(String serverUrl, String serverId) async {
    // Do nothing in tests
  }

  @override
  Future<void> addHost(String serverId, String name, String instance) async {
    // Do nothing in tests
  }

  @override
  Future<void> deleteHost(String hostId, String serverId) async {
    // Do nothing in tests
  }

  @override
  Future<void> setActiveHost(String hostId, String serverId) async {
    // Do nothing in tests
  }

  @override
  void resetError() {
    // Do nothing in tests
  }
}
