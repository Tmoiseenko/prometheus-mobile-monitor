import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';
import 'package:prometheus_mobile_monitor/features/metrics/data/models/prometheus_response.dart';

/// Client for interacting with Prometheus HTTP API
class PrometheusApiClient {
  final Dio _dio;

  PrometheusApiClient({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 10),
                sendTimeout: const Duration(seconds: 10),
                validateStatus: (status) {
                  // Accept all status codes to handle them manually
                  return status != null && status < 500;
                },
              ),
            );

  /// Performs an instant query against Prometheus
  /// 
  /// [serverUrl] - Base URL of the Prometheus server (e.g., "http://localhost:9090")
  /// [promQL] - PromQL query string
  /// [time] - Optional evaluation timestamp (defaults to current time)
  /// 
  /// Returns Either<Failure, PrometheusResponse>
  Future<Either<Failure, PrometheusResponse>> query(
    String serverUrl,
    String promQL, {
    DateTime? time,
  }) async {
    try {
      final url = _buildUrl(serverUrl, '/api/v1/query');
      final queryParams = <String, dynamic>{
        'query': promQL,
        if (time != null) 'time': time.millisecondsSinceEpoch / 1000,
      };

      final response = await _dio.get(
        url,
        queryParameters: queryParams,
      );

      return _handleResponse(response);
    } on DioException catch (e) {
      return Left(_handleDioException(e));
    } catch (e) {
      return Left(
        NetworkFailure(
          'Unexpected error during query: ${e.toString()}',
          originalError: e,
        ),
      );
    }
  }

  /// Performs a range query against Prometheus
  /// 
  /// [serverUrl] - Base URL of the Prometheus server
  /// [promQL] - PromQL query string
  /// [start] - Start timestamp
  /// [end] - End timestamp
  /// [step] - Query resolution step (e.g., "15s", "1m", "5m")
  /// 
  /// Returns Either<Failure, PrometheusResponse>
  Future<Either<Failure, PrometheusResponse>> queryRange(
    String serverUrl,
    String promQL, {
    required DateTime start,
    required DateTime end,
    required String step,
  }) async {
    try {
      final url = _buildUrl(serverUrl, '/api/v1/query_range');
      final queryParams = <String, dynamic>{
        'query': promQL,
        'start': start.millisecondsSinceEpoch / 1000,
        'end': end.millisecondsSinceEpoch / 1000,
        'step': step,
      };

      final response = await _dio.get(
        url,
        queryParameters: queryParams,
      );

      return _handleResponse(response);
    } on DioException catch (e) {
      return Left(_handleDioException(e));
    } catch (e) {
      return Left(
        NetworkFailure(
          'Unexpected error during range query: ${e.toString()}',
          originalError: e,
        ),
      );
    }
  }

  /// Checks the health/availability of a Prometheus server
  /// 
  /// [serverUrl] - Base URL of the Prometheus server
  /// 
  /// Returns Either<Failure, bool> - true if server is healthy
  Future<Either<Failure, bool>> checkHealth(String serverUrl) async {
    try {
      final url = _buildUrl(serverUrl, '/-/healthy');
      
      final response = await _dio.get(url);

      if (response.statusCode == 200) {
        return const Right(true);
      } else {
        return Left(
          ServerFailure(
            'Server returned unhealthy status: ${response.statusCode}',
            code: response.statusCode.toString(),
          ),
        );
      }
    } on DioException catch (e) {
      return Left(_handleDioException(e));
    } catch (e) {
      return Left(
        NetworkFailure(
          'Unexpected error during health check: ${e.toString()}',
          originalError: e,
        ),
      );
    }
  }

  /// Gets the list of targets (hosts) from Prometheus
  /// 
  /// [serverUrl] - Base URL of the Prometheus server
  /// 
  /// Returns Either<Failure, List<Map<String, dynamic>>> - List of target information
  /// Each target contains: labels (including instance), health status, etc.
  Future<Either<Failure, List<Map<String, dynamic>>>> getTargets(
    String serverUrl,
  ) async {
    try {
      final url = _buildUrl(serverUrl, '/api/v1/targets');
      
      final response = await _dio.get(url);

      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        
        // Check if response has the expected structure
        if (data['status'] == 'success' && data['data'] != null) {
          final responseData = data['data'] as Map<String, dynamic>;
          
          // Extract active targets
          final activeTargets = responseData['activeTargets'] as List<dynamic>?;
          
          if (activeTargets != null) {
            // Convert to List<Map<String, dynamic>>
            final targets = activeTargets
                .map((target) => target as Map<String, dynamic>)
                .toList();
            
            return Right(targets);
          } else {
            // No active targets found
            return const Right([]);
          }
        } else {
          // Handle Prometheus error response
          final error = data['error'] as String?;
          final errorType = data['errorType'] as String?;
          
          return Left(
            ServerFailure(
              error ?? 'Failed to get targets',
              code: errorType,
            ),
          );
        }
      } else {
        return Left(
          ServerFailure(
            'Server returned error status: ${response.statusCode}',
            code: response.statusCode.toString(),
          ),
        );
      }
    } on DioException catch (e) {
      return Left(_handleDioException(e));
    } catch (e) {
      return Left(
        ParsingFailure(
          'Failed to parse targets response: ${e.toString()}',
          originalError: e,
        ),
      );
    }
  }

  /// Builds a complete URL from server URL and path
  String _buildUrl(String serverUrl, String path) {
    // Remove trailing slash from serverUrl if present
    final baseUrl = serverUrl.endsWith('/') 
        ? serverUrl.substring(0, serverUrl.length - 1)
        : serverUrl;
    
    // Ensure path starts with /
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    
    return '$baseUrl$normalizedPath';
  }

  /// Handles the HTTP response and converts it to Either<Failure, PrometheusResponse>
  Either<Failure, PrometheusResponse> _handleResponse(Response response) {
    try {
      if (response.statusCode == 200) {
        final prometheusResponse = PrometheusResponse.fromJson(
          response.data as Map<String, dynamic>,
        );

        if (prometheusResponse.isSuccess) {
          return Right(prometheusResponse);
        } else {
          return Left(
            ServerFailure(
              prometheusResponse.error ?? 'Unknown Prometheus error',
              code: prometheusResponse.errorType,
            ),
          );
        }
      } else if (response.statusCode != null && response.statusCode! >= 400) {
        // Handle 4xx errors
        String errorMessage = 'Server error: ${response.statusCode}';
        
        // Try to extract error message from response
        if (response.data is Map<String, dynamic>) {
          final data = response.data as Map<String, dynamic>;
          if (data.containsKey('error')) {
            errorMessage = data['error'].toString();
          }
        }

        return Left(
          ServerFailure(
            errorMessage,
            code: response.statusCode.toString(),
          ),
        );
      } else {
        return Left(
          ServerFailure(
            'Unexpected status code: ${response.statusCode}',
            code: response.statusCode.toString(),
          ),
        );
      }
    } catch (e) {
      return Left(
        ParsingFailure(
          'Failed to parse Prometheus response: ${e.toString()}',
          originalError: e,
        ),
      );
    }
  }

  /// Converts DioException to appropriate Failure type
  Failure _handleDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return NetworkFailure(
          'Connection timeout: ${e.message}',
          code: 'TIMEOUT',
          originalError: e,
        );

      case DioExceptionType.connectionError:
        return NetworkFailure(
          'Connection error: Unable to reach server',
          code: 'CONNECTION_ERROR',
          originalError: e,
        );

      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode;
        final message = e.response?.data?.toString() ?? e.message ?? 'Unknown error';
        
        if (statusCode != null && statusCode >= 500) {
          return ServerFailure(
            'Server error ($statusCode): $message',
            code: statusCode.toString(),
            originalError: e,
          );
        } else if (statusCode != null && statusCode >= 400) {
          return ServerFailure(
            'Client error ($statusCode): $message',
            code: statusCode.toString(),
            originalError: e,
          );
        } else {
          return ServerFailure(
            'Bad response: $message',
            code: statusCode?.toString(),
            originalError: e,
          );
        }

      case DioExceptionType.cancel:
        return NetworkFailure(
          'Request cancelled',
          code: 'CANCELLED',
          originalError: e,
        );

      case DioExceptionType.badCertificate:
        return NetworkFailure(
          'SSL certificate error',
          code: 'BAD_CERTIFICATE',
          originalError: e,
        );

      case DioExceptionType.unknown:
      default:
        return NetworkFailure(
          'Network error: ${e.message ?? "Unknown error"}',
          code: 'UNKNOWN',
          originalError: e,
        );
    }
  }
}
