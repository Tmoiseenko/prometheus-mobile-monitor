# AuthProvider Usage Guide

## Overview

The AuthProvider manages authentication state using Riverpod. It handles Google Sign-In authentication and maintains four distinct states:

- **AuthInitial**: No authentication attempt yet
- **AuthLoading**: Authentication in progress
- **AuthAuthenticated**: User is successfully signed in
- **AuthError**: Authentication failed

## Setup

The provider is already configured with all necessary dependencies:

```dart
// Provider hierarchy:
googleAuthClientProvider → authRepositoryProvider → authProvider
```

## Usage in Widgets

### 1. Wrap your app with ProviderScope

```dart
void main() {
  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}
```

### 2. Watch the auth state in your widgets

```dart
class AuthScreen extends ConsumerWidget {
  const AuthScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    return authState.when(
      initial: () => _buildInitialState(ref),
      loading: () => _buildLoadingState(),
      authenticated: (user) => _buildAuthenticatedState(user),
      error: (failure) => _buildErrorState(failure, ref),
    );
  }

  Widget _buildInitialState(WidgetRef ref) {
    return Center(
      child: ElevatedButton(
        onPressed: () {
          ref.read(authProvider.notifier).signInWithGoogle();
        },
        child: const Text('Войти через Google'),
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }

  Widget _buildAuthenticatedState(User user) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('Добро пожаловать, ${user.displayName}!'),
          if (user.photoUrl != null)
            CircleAvatar(
              backgroundImage: NetworkImage(user.photoUrl!),
            ),
        ],
      ),
    );
  }

  Widget _buildErrorState(Failure failure, WidgetRef ref) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('Ошибка: ${failure.message}'),
          ElevatedButton(
            onPressed: () {
              ref.read(authProvider.notifier).resetError();
            },
            child: const Text('Попробовать снова'),
          ),
        ],
      ),
    );
  }
}
```

### 3. Alternative: Using pattern matching

```dart
class AuthScreen extends ConsumerWidget {
  const AuthScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    if (authState is AuthInitial) {
      return _buildInitialState(ref);
    } else if (authState is AuthLoading) {
      return _buildLoadingState();
    } else if (authState is AuthAuthenticated) {
      return _buildAuthenticatedState(authState.user);
    } else if (authState is AuthError) {
      return _buildErrorState(authState.failure, ref);
    }

    return const SizedBox.shrink();
  }
}
```

## Available Methods

### Sign In

```dart
ref.read(authProvider.notifier).signInWithGoogle();
```

### Sign Out

```dart
ref.read(authProvider.notifier).signOut();
```

### Reset Error State

```dart
ref.read(authProvider.notifier).resetError();
```

## State Flow

```
AuthInitial
    ↓ (signInWithGoogle called)
AuthLoading
    ↓ (success)
AuthAuthenticated
    ↓ (signOut called)
AuthLoading
    ↓ (success)
AuthInitial

OR

AuthInitial
    ↓ (signInWithGoogle called)
AuthLoading
    ↓ (failure)
AuthError
    ↓ (resetError called)
AuthInitial
```

## Automatic Authentication Check

The AuthProvider automatically checks if a user is already authenticated when initialized. This means:

- If the user was previously signed in, they will be automatically signed in on app restart
- The state will transition from `AuthInitial` to `AuthAuthenticated` automatically
- No manual intervention is needed

## Testing

The provider is fully tested with unit tests covering:
- Initialization with different states
- Sign in success and failure
- Sign out success and failure
- Error reset functionality
- State transitions

See `test/features/auth/presentation/providers/auth_provider_test.dart` for examples.
