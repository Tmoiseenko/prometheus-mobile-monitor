import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prometheus_mobile_monitor/core/utils/responsive.dart';
import 'package:prometheus_mobile_monitor/features/metrics/presentation/providers/metrics_provider.dart';
import 'package:prometheus_mobile_monitor/features/metrics/presentation/providers/metrics_state.dart';
import 'package:prometheus_mobile_monitor/features/metrics/presentation/widgets/metrics_dashboard.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/providers/host_provider.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/providers/host_state.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/providers/server_provider.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/providers/server_state.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/screens/server_list_screen.dart';
import 'package:prometheus_mobile_monitor/features/servers/presentation/screens/host_selection_screen.dart';
import 'package:intl/intl.dart';

/// Home screen that displays metrics dashboard or prompts for setup
/// 
/// Handles different states:
/// - No servers: prompts to add a server
/// - No host selected: prompts to select a host
/// - Host selected: displays metrics dashboard
/// 
/// Validates: Requirements 4.1, 4.2, 4.3, 4.4, 4.5, 10.6
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Load initial data
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  /// Load servers and hosts data
  Future<void> _loadData() async {
    print('HomeScreen: Loading data...');
    
    // Load servers first and wait
    await ref.read(serverProvider.notifier).loadServers();
    print('HomeScreen: Servers loaded');
    
    // Try to load active host
    final activeHost = await ref.read(hostProvider.notifier).getActiveHost();
    print('HomeScreen: Active host: ${activeHost?.name ?? "none"}');
    
    if (activeHost != null) {
      // Load hosts for the active host's server
      await ref.read(hostProvider.notifier).loadHostsForServer(activeHost.serverId);
      print('HomeScreen: Hosts loaded for server ${activeHost.serverId}');
      
      // Load metrics for the active host
      final serverState = ref.read(serverProvider);
      print('HomeScreen: Server state: $serverState');
      
      if (serverState is ServerLoaded) {
        final server = serverState.servers.firstWhere(
          (s) => s.id == activeHost.serverId,
          orElse: () => serverState.servers.first,
        );
        
        print('HomeScreen: Loading metrics for ${server.url} / ${activeHost.instance}');
        _loadMetrics(server.url, activeHost.instance);
      } else {
        print('HomeScreen: Server state is not ServerLoaded, waiting...');
        // Wait a bit and try again
        await Future.delayed(const Duration(milliseconds: 500));
        final newServerState = ref.read(serverProvider);
        if (newServerState is ServerLoaded) {
          final server = newServerState.servers.firstWhere(
            (s) => s.id == activeHost.serverId,
            orElse: () => newServerState.servers.first,
          );
          print('HomeScreen: Loading metrics (retry) for ${server.url} / ${activeHost.instance}');
          _loadMetrics(server.url, activeHost.instance);
        }
      }
    } else {
      print('HomeScreen: No active host found');
      
      // Try to auto-select first host if available
      final serverState = ref.read(serverProvider);
      if (serverState is ServerLoaded && serverState.servers.isNotEmpty) {
        final firstServer = serverState.servers.first;
        print('HomeScreen: Trying to load hosts for first server: ${firstServer.name}');
        
        await ref.read(hostProvider.notifier).loadHostsForServer(firstServer.id);
        
        final hostState = ref.read(hostProvider);
        if (hostState is HostLoaded && hostState.hosts.isNotEmpty) {
          final firstHost = hostState.hosts.first;
          print('HomeScreen: Auto-selecting first host: ${firstHost.name}');
          
          // Set first host as active
          await ref.read(hostProvider.notifier).setActiveHost(firstHost.id, firstServer.id);
          
          // Load metrics
          print('HomeScreen: Loading metrics for auto-selected host');
          _loadMetrics(firstServer.url, firstHost.instance);
        } else {
          print('HomeScreen: No hosts available for auto-selection');
        }
      }
    }
  }

  /// Load metrics for a specific host
  void _loadMetrics(String serverUrl, String instance) {
    print('HomeScreen: _loadMetrics called with serverUrl=$serverUrl, instance=$instance');
    final metricsNotifier = ref.read(metricsProvider.notifier);
    metricsNotifier.loadMetrics(serverUrl, instance);
    metricsNotifier.startAutoRefresh(serverUrl, instance);
    print('HomeScreen: Metrics loading started');
  }

  /// Handle pull-to-refresh
  /// Validates: Requirements 10.6
  Future<void> _handleRefresh() async {
    final hostState = ref.read(hostProvider);
    final serverState = ref.read(serverProvider);
    
    if (hostState is HostLoaded && 
        hostState.activeHost != null &&
        serverState is ServerLoaded) {
      final activeHost = hostState.activeHost!;
      final server = serverState.servers.firstWhere(
        (s) => s.id == activeHost.serverId,
        orElse: () => serverState.servers.first,
      );
      
      await ref.read(metricsProvider.notifier).refreshMetrics(
        server.url,
        activeHost.instance,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final serverState = ref.watch(serverProvider);
    final hostState = ref.watch(hostProvider);
    final metricsState = ref.watch(metricsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Prometheus Monitor'),
        actions: [
          // Settings button
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ServerListScreen(),
                ),
              );
            },
            tooltip: 'Настройки серверов',
          ),
        ],
      ),
      body: _buildBody(context, serverState, hostState, metricsState),
    );
  }

  /// Build the main body based on current state
  Widget _buildBody(
    BuildContext context,
    ServerState serverState,
    HostState hostState,
    MetricsState metricsState,
  ) {
    // Handle no servers state
    // Validates: Requirements 4.1
    if (serverState is ServerLoaded && serverState.servers.isEmpty) {
      return _buildNoServersPrompt(context);
    }

    // Handle no host selected state
    // Validates: Requirements 4.2
    if (hostState is HostLoaded && hostState.activeHost == null) {
      return _buildNoHostPrompt(context, serverState);
    }

    // Handle metrics states
    // Validates: Requirements 4.3
    if (hostState is HostLoaded && hostState.activeHost != null) {
      return _buildMetricsView(
        context,
        serverState,
        hostState,
        metricsState,
      );
    }

    // Loading state
    return const Center(
      child: CircularProgressIndicator(),
    );
  }

  /// Build prompt to add a server
  /// Validates: Requirements 4.1
  Widget _buildNoServersPrompt(BuildContext context) {
    return Center(
      child: Padding(
        padding: Responsive.padding(context),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.dns_outlined,
              size: Responsive.value(
                context: context,
                mobile: 80,
                tablet: 100,
                desktop: 120,
              ),
              color: Theme.of(context).colorScheme.primary.withOpacity(0.5),
            ),
            SizedBox(height: Responsive.spacing(context) * 3),
            Text(
              'Нет серверов',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: Responsive.spacing(context) * 2),
            Text(
              'Добавьте сервер Prometheus для начала мониторинга',
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: Responsive.spacing(context) * 4),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ServerListScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Добавить сервер'),
            ),
          ],
        ),
      ),
    );
  }

  /// Build prompt to select a host
  /// Validates: Requirements 4.2
  Widget _buildNoHostPrompt(BuildContext context, ServerState serverState) {
    return Center(
      child: Padding(
        padding: Responsive.padding(context),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.computer_outlined,
              size: Responsive.value(
                context: context,
                mobile: 80,
                tablet: 100,
                desktop: 120,
              ),
              color: Theme.of(context).colorScheme.primary.withOpacity(0.5),
            ),
            SizedBox(height: Responsive.spacing(context) * 3),
            Text(
              'Хост не выбран',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: Responsive.spacing(context) * 2),
            Text(
              'Выберите хост для мониторинга метрик',
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: Responsive.spacing(context) * 4),
            ElevatedButton.icon(
              onPressed: () {
                if (serverState is ServerLoaded && serverState.servers.isNotEmpty) {
                  final firstServer = serverState.servers.first;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => HostSelectionScreen(
                        server: firstServer,
                      ),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('Выбрать хост'),
            ),
          ],
        ),
      ),
    );
  }

  /// Build metrics view with dashboard
  /// Validates: Requirements 4.3, 10.1, 10.5, 10.6
  Widget _buildMetricsView(
    BuildContext context,
    ServerState serverState,
    HostState hostState,
    MetricsState metricsState,
  ) {
    final activeHost = (hostState as HostLoaded).activeHost!;
    
    return RefreshIndicator(
      onRefresh: _handleRefresh,
      child: CustomScrollView(
        slivers: [
          // Host info header
          SliverToBoxAdapter(
            child: _buildHostHeader(context, activeHost, serverState),
          ),
          
          // Last updated timestamp
          if (metricsState is MetricsLoaded || metricsState is MetricsError)
            SliverToBoxAdapter(
              child: _buildLastUpdated(context, metricsState),
            ),
          
          // Metrics dashboard or loading/error state
          _buildMetricsContent(context, metricsState),
        ],
      ),
    );
  }

  /// Build host header with name and server info
  Widget _buildHostHeader(
    BuildContext context,
    dynamic activeHost,
    ServerState serverState,
  ) {
    String serverName = 'Unknown Server';
    if (serverState is ServerLoaded) {
      final server = serverState.servers.firstWhere(
        (s) => s.id == activeHost.serverId,
        orElse: () => serverState.servers.first,
      );
      serverName = server.name;
    }

    return Card(
      margin: EdgeInsets.all(Responsive.spacing(context) * 2),
      child: Padding(
        padding: Responsive.padding(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.computer,
                  color: Theme.of(context).colorScheme.primary,
                ),
                SizedBox(width: Responsive.spacing(context)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activeHost.name,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        serverName,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.swap_horiz),
                  onPressed: () {
                    if (serverState is ServerLoaded) {
                      final server = serverState.servers.firstWhere(
                        (s) => s.id == activeHost.serverId,
                        orElse: () => serverState.servers.first,
                      );
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => HostSelectionScreen(
                            server: server,
                          ),
                        ),
                      );
                    }
                  },
                  tooltip: 'Сменить хост',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Build last updated timestamp
  /// Validates: Requirements 10.5
  Widget _buildLastUpdated(BuildContext context, MetricsState metricsState) {
    DateTime? lastUpdated;
    
    if (metricsState is MetricsLoaded) {
      lastUpdated = metricsState.lastUpdated;
    } else if (metricsState is MetricsError) {
      lastUpdated = metricsState.lastUpdated;
    }

    if (lastUpdated == null) return const SizedBox.shrink();

    final formatter = DateFormat('HH:mm:ss');
    final timeString = formatter.format(lastUpdated);

    return Padding(
      padding: Responsive.horizontalPadding(context),
      child: Text(
        'Обновлено: $timeString',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
        ),
      ),
    );
  }

  /// Build metrics content based on state
  Widget _buildMetricsContent(BuildContext context, MetricsState metricsState) {
    if (metricsState is MetricsLoading) {
      return const SliverFillRemaining(
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (metricsState is MetricsLoaded) {
      return SliverToBoxAdapter(
        child: MetricsDashboard(snapshot: metricsState.snapshot),
      );
    }

    if (metricsState is MetricsError) {
      // Show error with last snapshot if available
      if (metricsState.lastSnapshot != null) {
        return SliverList(
          delegate: SliverChildListDelegate([
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Ошибка обновления: ${metricsState.failure.message}',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            MetricsDashboard(snapshot: metricsState.lastSnapshot!),
          ]),
        );
      }

      // Show error without snapshot
      return SliverFillRemaining(
        child: Center(
          child: Padding(
            padding: Responsive.padding(context),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: Responsive.value(
                    context: context,
                    mobile: 64,
                    tablet: 80,
                    desktop: 96,
                  ),
                  color: Theme.of(context).colorScheme.error,
                ),
                SizedBox(height: Responsive.spacing(context) * 2),
                Text(
                  'Ошибка загрузки метрик',
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: Responsive.spacing(context)),
                Text(
                  metricsState.failure.message,
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: Responsive.spacing(context) * 3),
                ElevatedButton.icon(
                  onPressed: _handleRefresh,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Повторить'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return const SliverFillRemaining(
      child: Center(
        child: Text('Нет данных'),
      ),
    );
  }

  @override
  void dispose() {
    // Stop auto-refresh when leaving the screen
    ref.read(metricsProvider.notifier).stopAutoRefresh();
    super.dispose();
  }
}
