import 'package:dartz/dartz.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';

/// Type alias for Either with Failure on the left
typedef ResultFuture<T> = Future<Either<Failure, T>>;
typedef ResultVoid = Future<Either<Failure, void>>;
