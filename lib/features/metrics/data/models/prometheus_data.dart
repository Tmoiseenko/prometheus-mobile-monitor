import 'package:prometheus_mobile_monitor/features/metrics/data/models/prometheus_result.dart';

/// PrometheusData model representing the data section of Prometheus API response
class PrometheusData {
  final String resultType;
  final List<PrometheusResult> result;

  const PrometheusData({
    required this.resultType,
    required this.result,
  });

  /// Create PrometheusData from JSON
  factory PrometheusData.fromJson(Map<String, dynamic> json) {
    return PrometheusData(
      resultType: json['resultType'] as String,
      result: (json['result'] as List)
          .map((e) => PrometheusResult.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  /// Convert PrometheusData to JSON
  Map<String, dynamic> toJson() {
    return {
      'resultType': resultType,
      'result': result.map((e) => e.toJson()).toList(),
    };
  }
}
