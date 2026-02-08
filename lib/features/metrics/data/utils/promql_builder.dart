/// Helper class for building PromQL queries for various metrics
/// 
/// This class provides methods to construct PromQL queries for different
/// system metrics like CPU, RAM, Swap, Disk usage, and system information.
/// 
/// All queries are designed to work with node_exporter metrics.
class PromQLBuilder {
  /// Builds a PromQL query for CPU usage percentage
  /// 
  /// Returns the average CPU usage across all cores for the specified instance.
  /// Formula: 100 - (avg idle time * 100)
  /// 
  /// [instance] - The instance identifier (e.g., "localhost:9100")
  /// 
  /// Example output: 85.5 (meaning 85.5% CPU usage)
  static String buildCpuUsageQuery(String instance) {
    return '100 - (avg by (instance) (rate(node_cpu_seconds_total{mode="idle",instance="$instance"}[5m])) * 100)';
  }

  /// Builds a PromQL query for RAM usage percentage
  /// 
  /// Returns the percentage of RAM currently in use.
  /// Formula: 100 * (1 - (available / total))
  /// 
  /// [instance] - The instance identifier (e.g., "localhost:9100")
  /// 
  /// Example output: 65.2 (meaning 65.2% RAM usage)
  static String buildRamUsageQuery(String instance) {
    return '100 * (1 - (node_memory_MemAvailable_bytes{instance="$instance"} / node_memory_MemTotal_bytes{instance="$instance"}))';
  }

  /// Builds a PromQL query for Swap usage percentage
  /// 
  /// Returns the percentage of Swap space currently in use.
  /// Formula: 100 * (1 - (free / total))
  /// 
  /// [instance] - The instance identifier (e.g., "localhost:9100")
  /// 
  /// Example output: 10.5 (meaning 10.5% Swap usage)
  static String buildSwapUsageQuery(String instance) {
    return '100 * (1 - (node_memory_SwapFree_bytes{instance="$instance"} / node_memory_SwapTotal_bytes{instance="$instance"}))';
  }

  /// Builds a PromQL query for disk usage percentage
  /// 
  /// Returns the percentage of disk space used on the root filesystem.
  /// Formula: 100 * (1 - (available / total))
  /// 
  /// [instance] - The instance identifier (e.g., "localhost:9100")
  /// [mountpoint] - The filesystem mountpoint (defaults to "/")
  /// 
  /// Example output: 45.8 (meaning 45.8% disk usage)
  static String buildDiskUsageQuery(String instance, {String mountpoint = '/'}) {
    return '100 * (1 - (node_filesystem_avail_bytes{instance="$instance",mountpoint="$mountpoint"} / node_filesystem_size_bytes{instance="$instance",mountpoint="$mountpoint"}))';
  }

  /// Builds a PromQL query for CPU count
  /// 
  /// Returns the number of CPU cores available on the system.
  /// 
  /// [instance] - The instance identifier (e.g., "localhost:9100")
  /// 
  /// Example output: 8 (meaning 8 CPU cores)
  static String buildCpuCountQuery(String instance) {
    return 'count(node_cpu_seconds_total{instance="$instance",mode="idle"})';
  }

  /// Builds a PromQL query for total RAM in gigabytes
  /// 
  /// Returns the total amount of RAM in GB.
  /// 
  /// [instance] - The instance identifier (e.g., "localhost:9100")
  /// 
  /// Example output: 16.0 (meaning 16 GB of RAM)
  static String buildTotalRamQuery(String instance) {
    return 'node_memory_MemTotal_bytes{instance="$instance"} / 1024 / 1024 / 1024';
  }

  /// Builds a PromQL query for total disk space in gigabytes
  /// 
  /// Returns the total disk space in GB for the specified filesystem.
  /// 
  /// [instance] - The instance identifier (e.g., "localhost:9100")
  /// [mountpoint] - The filesystem mountpoint (defaults to "/")
  /// 
  /// Example output: 500.0 (meaning 500 GB total disk space)
  static String buildTotalDiskQuery(String instance, {String mountpoint = '/'}) {
    return 'node_filesystem_size_bytes{instance="$instance",mountpoint="$mountpoint"} / 1024 / 1024 / 1024';
  }

  /// Builds a PromQL query for total Swap space in gigabytes
  /// 
  /// Returns the total amount of Swap space in GB.
  /// 
  /// [instance] - The instance identifier (e.g., "localhost:9100")
  /// 
  /// Example output: 8.0 (meaning 8 GB of Swap)
  static String buildTotalSwapQuery(String instance) {
    return 'node_memory_SwapTotal_bytes{instance="$instance"} / 1024 / 1024 / 1024';
  }

  /// Builds a PromQL query for system uptime in seconds
  /// 
  /// Returns the number of seconds the system has been running.
  /// Formula: current time - boot time
  /// 
  /// [instance] - The instance identifier (e.g., "localhost:9100")
  /// 
  /// Example output: 86400 (meaning 1 day uptime)
  static String buildUptimeQuery(String instance) {
    return 'node_time_seconds{instance="$instance"} - node_boot_time_seconds{instance="$instance"}';
  }

  /// Validates that an instance string is not empty
  /// 
  /// Throws [ArgumentError] if the instance is empty
  static void validateInstance(String instance) {
    if (instance.isEmpty) {
      throw ArgumentError('Instance cannot be empty');
    }
  }

  /// Builds a generic PromQL query with instance filter
  /// 
  /// This is a utility method for building custom queries with instance filtering.
  /// 
  /// [metricName] - The Prometheus metric name
  /// [instance] - The instance identifier
  /// [additionalFilters] - Optional additional label filters (e.g., {"mode": "idle"})
  /// 
  /// Example: buildQuery("node_cpu_seconds_total", "localhost:9100", {"mode": "idle"})
  /// Returns: node_cpu_seconds_total{instance="localhost:9100",mode="idle"}
  static String buildQuery(
    String metricName,
    String instance, {
    Map<String, String>? additionalFilters,
  }) {
    validateInstance(instance);

    final filters = <String>['instance="$instance"'];
    
    if (additionalFilters != null) {
      additionalFilters.forEach((key, value) {
        filters.add('$key="$value"');
      });
    }

    return '$metricName{${filters.join(',')}}';
  }
}
