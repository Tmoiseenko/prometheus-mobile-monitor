import 'package:equatable/equatable.dart';

/// Base class for all failures in the application
abstract class Failure extends Equatable {
  final String message;
  final String? code;
  final dynamic originalError;

  const Failure(
    this.message, {
    this.code,
    this.originalError,
  });

  @override
  List<Object?> get props => [message, code, originalError];
}

/// Network-related failures (no connection, timeout)
class NetworkFailure extends Failure {
  const NetworkFailure(super.message, {super.code, super.originalError});
}

/// Server-related failures (4xx, 5xx errors)
class ServerFailure extends Failure {
  const ServerFailure(super.message, {super.code, super.originalError});
}

/// Authentication-related failures
class AuthFailure extends Failure {
  const AuthFailure(super.message, {super.code, super.originalError});
}

/// Local storage/cache failures
class CacheFailure extends Failure {
  const CacheFailure(super.message, {super.code, super.originalError});
}

/// Input validation failures
class ValidationFailure extends Failure {
  const ValidationFailure(super.message, {super.code, super.originalError});
}

/// JSON/data parsing failures
class ParsingFailure extends Failure {
  const ParsingFailure(super.message, {super.code, super.originalError});
}

/// Unexpected/unhandled failures
class UnexpectedFailure extends Failure {
  const UnexpectedFailure({
    required String message,
    String? code,
    dynamic originalError,
  }) : super(message, code: code, originalError: originalError);
}
