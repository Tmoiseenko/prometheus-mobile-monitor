/// PrometheusResult model representing a single result from Prometheus API
class PrometheusResult {
  final Map<String, String> metric;
  final List<dynamic>? value; // [timestamp, value] for instant queries
  final List<List<dynamic>>? values; // [[timestamp, value], ...] for range queries

  const PrometheusResult({
    required this.metric,
    this.value,
    this.values,
  });

  /// Create PrometheusResult from JSON
  factory PrometheusResult.fromJson(Map<String, dynamic> json) {
    // Convert metric map to Map<String, String>, handling numeric values
    final metricMap = json['metric'] as Map;
    final convertedMetric = <String, String>{};
    metricMap.forEach((key, value) {
      convertedMetric[key.toString()] = value.toString();
    });

    return PrometheusResult(
      metric: convertedMetric,
      value: json['value'] as List<dynamic>?,
      values: json['values'] != null
          ? (json['values'] as List).map((e) => e as List<dynamic>).toList()
          : null,
    );
  }

  /// Extract the value from an instant query result
  double? get instantValue {
    if (value == null || value!.length < 2) return null;
    final val = value![1];
    if (val is num) return val.toDouble();
    if (val is String) return double.tryParse(val);
    return null;
  }

  /// Extract the timestamp from an instant query result
  DateTime? get instantTimestamp {
    if (value == null || value!.isEmpty) return null;
    final timestamp = value![0];
    if (timestamp is num) {
      return DateTime.fromMillisecondsSinceEpoch((timestamp * 1000).toInt());
    }
    return null;
  }

  /// Convert PrometheusResult to JSON
  Map<String, dynamic> toJson() {
    return {
      'metric': metric,
      if (value != null) 'value': value,
      if (values != null) 'values': values,
    };
  }
}
