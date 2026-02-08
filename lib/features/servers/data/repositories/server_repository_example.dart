// ignore_for_file: unused_local_variable, avoid_print

import 'package:prometheus_mobile_monitor/core/storage/local_storage_service.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/datasources/prometheus_api_client.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/repositories/server_repository.dart';
import 'package:prometheus_mobile_monitor/features/servers/data/models/prometheus_server_model.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';

/// Example usage of ServerRepository
/// 
/// This file demonstrates how to use the ServerRepository for managing
/// Prometheus servers in the application.
void main() async {
  // Initialize dependencies
  final storageService = LocalStorageService();
  final apiClient = PrometheusApiClient();

  // Create repository instance
  final repository = ServerRepository(
    storageService: storageService,
    apiClient: apiClient,
  );

  // Example 1: Add a new server
  print('Example 1: Adding a new server');
  final addResult = await repository.addServer(
    'http://localhost:9090',
    'Local Prometheus Server',
  );

  addResult.fold(
    (failure) => print('Failed to add server: ${failure.message}'),
    (server) {
      print('Server added successfully!');
      print('  ID: ${server.id}');
      print('  Name: ${server.name}');
      print('  URL: ${server.url}');
      print('  Available: ${server.isAvailable}');
      print('  Last Checked: ${server.lastChecked}');
    },
  );

  // Example 2: Get all servers
  print('\nExample 2: Getting all servers');
  final getResult = await repository.getServers();

  getResult.fold(
    (failure) => print('Failed to get servers: ${failure.message}'),
    (servers) {
      print('Found ${servers.length} server(s)');
      for (final server in servers) {
        print('  - ${server.name} (${server.url})');
      }
    },
  );

  // Example 3: Check server availability
  print('\nExample 3: Checking server availability');
  final availabilityResult = await repository.checkServerAvailability(
    'http://localhost:9090',
  );

  availabilityResult.fold(
    (failure) => print('Failed to check availability: ${failure.message}'),
    (isAvailable) => print('Server is ${isAvailable ? "available" : "unavailable"}'),
  );

  // Example 4: Update a server
  print('\nExample 4: Updating a server');
  
  // First, get the server to update
  final serversResult = await repository.getServers();
  await serversResult.fold(
    (failure) async => print('Failed to get servers: ${failure.message}'),
    (servers) async {
      if (servers.isNotEmpty) {
        final serverToUpdate = servers.first;
        
        // Create updated server (using copyWith if available on entity)
        final updatedServer = serverToUpdate;
        
        final updateResult = await repository.updateServer(updatedServer);
        
        updateResult.fold(
          (failure) => print('Failed to update server: ${failure.message}'),
          (_) => print('Server updated successfully!'),
        );
      } else {
        print('No servers to update');
      }
    },
  );

  // Example 5: Delete a server
  print('\nExample 5: Deleting a server');
  
  final serversToDelete = await repository.getServers();
  await serversToDelete.fold(
    (failure) async => print('Failed to get servers: ${failure.message}'),
    (servers) async {
      if (servers.isNotEmpty) {
        final serverToDelete = servers.first;
        
        final deleteResult = await repository.deleteServer(serverToDelete.id);
        
        deleteResult.fold(
          (failure) => print('Failed to delete server: ${failure.message}'),
          (_) => print('Server deleted successfully!'),
        );
      } else {
        print('No servers to delete');
      }
    },
  );

  // Example 6: Handle validation errors
  print('\nExample 6: Handling validation errors');
  final invalidResult = await repository.addServer(
    'not-a-valid-url',
    'Invalid Server',
  );

  invalidResult.fold(
    (failure) => print('Expected validation error: ${failure.message}'),
    (server) => print('This should not happen!'),
  );

  // Example 7: Add multiple servers
  print('\nExample 7: Adding multiple servers');
  final serversToAdd = [
    ('http://prometheus1.example.com', 'Production Server'),
    ('http://prometheus2.example.com', 'Staging Server'),
    ('http://localhost:9091', 'Development Server'),
  ];

  for (final (url, name) in serversToAdd) {
    final result = await repository.addServer(url, name);
    result.fold(
      (failure) => print('Failed to add $name: ${failure.message}'),
      (server) => print('Added: ${server.name}'),
    );
  }

  // Example 8: Check availability of multiple servers
  print('\nExample 8: Checking availability of all servers');
  final allServersResult = await repository.getServers();

  await allServersResult.fold(
    (failure) async => print('Failed to get servers: ${failure.message}'),
    (servers) async {
      for (final server in servers) {
        final availResult = await repository.checkServerAvailability(server.url);
        availResult.fold(
          (failure) => print('${server.name}: Error - ${failure.message}'),
          (isAvailable) => print('${server.name}: ${isAvailable ? "✓ Available" : "✗ Unavailable"}'),
        );
      }
    },
  );

  // Example 9: Error handling patterns
  print('\nExample 9: Comprehensive error handling');
  final result = await repository.addServer(
    'https://prometheus.example.com',
    'Example Server',
  );

  result.fold(
    (failure) {
      // Handle different failure types
      if (failure is ValidationFailure) {
        print('Validation error: ${failure.message}');
        // Show user-friendly message about URL format
      } else if (failure is NetworkFailure) {
        print('Network error: ${failure.message}');
        // Show retry option to user
      } else if (failure is CacheFailure) {
        print('Storage error: ${failure.message}');
        // Show error and suggest checking storage permissions
      } else {
        print('Unknown error: ${failure.message}');
      }
    },
    (server) {
      print('Success! Server ${server.name} added.');
      if (!server.isAvailable) {
        print('Warning: Server is currently unavailable');
        // Show warning to user but allow them to continue
      }
    },
  );
}

/// Example: Using ServerRepository with Riverpod
/// 
/// This shows how to integrate ServerRepository with Riverpod for state management
class ServerRepositoryProviderExample {
  // In a real app, you would define providers like this:
  
  /*
  final storageServiceProvider = Provider<LocalStorageService>((ref) {
    return LocalStorageService();
  });

  final apiClientProvider = Provider<PrometheusApiClient>((ref) {
    return PrometheusApiClient();
  });

  final serverRepositoryProvider = Provider<ServerRepository>((ref) {
    return ServerRepository(
      storageService: ref.watch(storageServiceProvider),
      apiClient: ref.watch(apiClientProvider),
    );
  });

  // Then use it in your UI or use cases:
  final serversProvider = FutureProvider<List<PrometheusServer>>((ref) async {
    final repository = ref.watch(serverRepositoryProvider);
    final result = await repository.getServers();
    
    return result.fold(
      (failure) => throw Exception(failure.message),
      (servers) => servers,
    );
  });
  */
}

/// Example: Common patterns and best practices
class ServerRepositoryBestPractices {
  final ServerRepository repository;

  ServerRepositoryBestPractices(this.repository);

  /// Pattern 1: Add server with user feedback
  Future<void> addServerWithFeedback(String url, String name) async {
    // Show loading indicator
    print('Adding server...');

    final result = await repository.addServer(url, name);

    result.fold(
      (failure) {
        // Hide loading, show error
        print('Error: ${failure.message}');
      },
      (server) {
        // Hide loading, show success
        print('Server added: ${server.name}');
        
        if (!server.isAvailable) {
          // Show warning but don't block
          print('Warning: Server is not currently reachable');
        }
      },
    );
  }

  /// Pattern 2: Refresh server availability
  Future<void> refreshServerAvailability(String serverId) async {
    // Get the server
    final serversResult = await repository.getServers();
    
    await serversResult.fold(
      (failure) async => print('Error: ${failure.message}'),
      (servers) async {
        final server = servers.firstWhere((s) => s.id == serverId);
        
        // Check availability
        final availResult = await repository.checkServerAvailability(server.url);
        
        await availResult.fold(
          (failure) async {
            // Update server as unavailable
            final updatedServer = PrometheusServerModel.fromEntity(server).copyWith(
              isAvailable: false,
              lastChecked: DateTime.now(),
            );
            await repository.updateServer(updatedServer);
          },
          (isAvailable) async {
            // Update server availability
            final updatedServer = PrometheusServerModel.fromEntity(server).copyWith(
              isAvailable: isAvailable,
              lastChecked: DateTime.now(),
            );
            await repository.updateServer(updatedServer);
          },
        );
      },
    );
  }

  /// Pattern 3: Batch operations with error collection
  Future<List<String>> addMultipleServers(
    List<(String url, String name)> servers,
  ) async {
    final errors = <String>[];

    for (final (url, name) in servers) {
      final result = await repository.addServer(url, name);
      
      result.fold(
        (failure) => errors.add('$name: ${failure.message}'),
        (_) => null,
      );
    }

    return errors;
  }
}
