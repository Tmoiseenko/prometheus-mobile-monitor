# Server Repository

## Overview

The `ServerRepository` is the implementation of `IServerRepository` that manages Prometheus servers in the application. It follows Clean Architecture principles by implementing the domain layer interface and using data layer components.

## Features

- **CRUD Operations**: Create, Read, Update, and Delete Prometheus servers
- **UUID Generation**: Automatically generates unique IDs for new servers
- **Availability Checking**: Verifies server health before saving
- **URL Validation**: Validates HTTP/HTTPS URLs before operations
- **Error Handling**: Returns `Either<Failure, T>` for functional error handling
- **Persistence**: Uses `LocalStorageService` for data storage
- **API Integration**: Uses `PrometheusApiClient` for health checks

## Dependencies

- `LocalStorageService`: For persisting server data
- `PrometheusApiClient`: For checking server availability
- `Uuid`: For generating unique server IDs

## Usage

### Creating a Repository Instance

```dart
final storageService = LocalStorageService();
final apiClient = PrometheusApiClient();

final repository = ServerRepository(
  storageService: storageService,
  apiClient: apiClient,
);
```

### Adding a Server

```dart
final result = await repository.addServer(
  'http://localhost:9090',
  'Local Prometheus',
);

result.fold(
  (failure) => print('Error: ${failure.message}'),
  (server) => print('Server added: ${server.name}'),
);
```

### Getting All Servers

```dart
final result = await repository.getServers();

result.fold(
  (failure) => print('Error: ${failure.message}'),
  (servers) => print('Found ${servers.length} servers'),
);
```

### Updating a Server

```dart
final updatedServer = server.copyWith(name: 'New Name');
final result = await repository.updateServer(updatedServer);

result.fold(
  (failure) => print('Error: ${failure.message}'),
  (_) => print('Server updated successfully'),
);
```

### Deleting a Server

```dart
final result = await repository.deleteServer(serverId);

result.fold(
  (failure) => print('Error: ${failure.message}'),
  (_) => print('Server deleted successfully'),
);
```

### Checking Server Availability

```dart
final result = await repository.checkServerAvailability(
  'http://localhost:9090',
);

result.fold(
  (failure) => print('Error: ${failure.message}'),
  (isAvailable) => print('Server available: $isAvailable'),
);
```

## URL Validation

The repository validates URLs before operations. Valid URLs must:

- Start with `http://` or `https://`
- Have a valid authority (host)
- Be properly formatted

Examples of valid URLs:
- `http://localhost:9090`
- `https://prometheus.example.com`
- `http://192.168.1.100:9090`
- `http://example.com/prometheus`

Examples of invalid URLs:
- `localhost:9090` (missing scheme)
- `ftp://localhost:9090` (wrong scheme)
- `http://` (missing authority)

## Error Handling

The repository returns different failure types:

- **ValidationFailure**: Invalid URL format
- **CacheFailure**: Storage operation failed
- **NetworkFailure**: Network/API operation failed
- **ServerFailure**: Prometheus server returned an error

## Behavior Notes

1. **Adding Servers**: When adding a server, the repository checks its availability. If the check fails, the server is still saved but marked as unavailable.

2. **UUID Generation**: Each new server gets a unique UUID v4 identifier.

3. **Availability Checks**: The repository uses the Prometheus `/-/healthy` endpoint to check server availability.

4. **Data Persistence**: All operations are immediately persisted to local storage using Hive.

## Testing

The repository is fully tested with:
- Unit tests for all CRUD operations
- URL validation tests
- Error handling tests
- Edge case tests

Run tests with:
```bash
flutter test test/features/servers/data/repositories/server_repository_test.dart
```

## Requirements Coverage

This implementation satisfies the following requirements:

- **2.2**: Adding and saving Prometheus servers
- **2.3**: URL validation before saving
- **2.4**: Checking server availability
- **2.5**: Allowing save even if server is unavailable
- **2.6**: Displaying list of all servers
- **2.7**: Editing and deleting servers
- **9.1**: Persisting servers locally
- **9.2**: Immediately saving changes

## Related Files

- Interface: `lib/features/servers/domain/repositories/i_server_repository.dart`
- Entity: `lib/features/servers/domain/entities/prometheus_server.dart`
- Model: `lib/features/servers/data/models/prometheus_server_model.dart`
- Tests: `test/features/servers/data/repositories/server_repository_test.dart`
