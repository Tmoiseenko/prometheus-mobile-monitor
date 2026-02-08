import 'package:equatable/equatable.dart';

/// MetricSnapshot entity representing a snapshot of all metrics at a point in time
class MetricSnapshot extends Equatable {
  final double cpuUsage;
  final double ramUsage;
  final double swapUsage;
  final double diskUsage;
  final int cpuCount;
  final double totalRamGB;
  final double totalDiskGB;
  final double totalSwapGB;
  final Duration uptime;
  final DateTime timestamp;

  const MetricSnapshot({
    required this.cpuUsage,
    required this.ramUsage,
    required this.swapUsage,
    required this.diskUsage,
    required this.cpuCount,
    required this.totalRamGB,
    required this.totalDiskGB,
    required this.totalSwapGB,
    required this.uptime,
    required this.timestamp,
  });

  @override
  List<Object?> get props => [
        cpuUsage,
        ramUsage,
        swapUsage,
        diskUsage,
        cpuCount,
        totalRamGB,
        totalDiskGB,
        totalSwapGB,
        uptime,
        timestamp,
      ];
}
