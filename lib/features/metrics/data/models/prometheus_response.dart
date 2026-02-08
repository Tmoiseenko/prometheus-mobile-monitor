import 'package:prometheus_mobile_monitor/features/metrics/data/models/prometheus_data.dart';

/// PrometheusResponse model representing the complete Prometheus API response
class PrometheusResponse {
  final String status;
  final PrometheusData? data;
  final String? error;
  final String? errorType;

  const PrometheusResponse({
    required this.status,
    this.data,
    this.error,
    this.errorType,
  });

  /// Create PrometheusResponse from JSON
  factory PrometheusResponse.fromJson(Map<String, dynamic> json) {
    return PrometheusResponse(
      status: json['status'] as String,
      data: json['data'] != null
          ? PrometheusData.fromJson(json['data'] as Map<String, dynamic>)
          : null,
      error: json['error'] as String?,
      errorType: json['errorType'] as String?,
    );
  }

  /// Convert PrometheusResponse to JSON
  Map<String, dynamic> toJson() {
    return {
      'status': status,
      if (data != null) 'data': data!.toJson(),
      if (error != null) 'error': error,
      if (errorType != null) 'errorType': errorType,
    };
  }

  /// Check if the response is successful
  bool get isSuccess => status == 'success';
}
