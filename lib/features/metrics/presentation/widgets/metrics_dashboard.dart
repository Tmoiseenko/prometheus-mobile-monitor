import 'package:flutter/material.dart';
import 'package:prometheus_mobile_monitor/core/utils/responsive.dart';
import 'package:prometheus_mobile_monitor/features/metrics/domain/entities/metric_snapshot.dart';
import 'package:prometheus_mobile_monitor/features/metrics/presentation/widgets/gauge_widget.dart';
import 'package:prometheus_mobile_monitor/features/metrics/presentation/widgets/info_card_widget.dart';

/// Dashboard widget that displays all metrics in a grid layout
/// 
/// Shows Gauge widgets for usage metrics (CPU, RAM, Swap, Disk)
/// and InfoCard widgets for system information (CPU count, total RAM, etc.)
/// 
/// Validates: Requirements 5.1-5.4, 6.1-6.5
class MetricsDashboard extends StatelessWidget {
  final MetricSnapshot snapshot;

  const MetricsDashboard({
    super.key,
    required this.snapshot,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: Responsive.padding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Usage Metrics Section
          Text(
            'Использование ресурсов',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: Responsive.spacing(context) * 2),
          
          // Gauge widgets in a grid
          _buildGaugeGrid(context),
          
          SizedBox(height: Responsive.spacing(context) * 4),
          
          // System Information Section
          Text(
            'Информация о системе',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: Responsive.spacing(context) * 2),
          
          // Info cards in a grid
          _buildInfoGrid(context),
        ],
      ),
    );
  }

  /// Build grid of gauge widgets for usage metrics
  /// Validates: Requirements 5.1-5.4
  Widget _buildGaugeGrid(BuildContext context) {
    // Determine number of columns based on screen size and orientation
    final crossAxisCount = Responsive.value(
      context: context,
      mobile: Responsive.isPortrait(context) ? 1 : 2,
      tablet: 2,
      desktop: 4,
    );
    
    return GridView.count(
      crossAxisCount: crossAxisCount,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: Responsive.spacing(context) * 2,
      crossAxisSpacing: Responsive.spacing(context) * 2,
      childAspectRatio: Responsive.value(
        context: context,
        mobile: 1.2,
        tablet: 1.1,
        desktop: 1.0,
      ),
      children: [
        // CPU Usage Gauge
        // Validates: Requirements 5.1
        GaugeWidget(
          title: 'Загрузка CPU',
          value: snapshot.cpuUsage,
          unit: '%',
        ),
        
        // RAM Usage Gauge
        // Validates: Requirements 5.2
        GaugeWidget(
          title: 'Загрузка RAM',
          value: snapshot.ramUsage,
          unit: '%',
        ),
        
        // Swap Usage Gauge
        // Validates: Requirements 5.3
        GaugeWidget(
          title: 'Загрузка Swap',
          value: snapshot.swapUsage,
          unit: '%',
        ),
        
        // Disk Usage Gauge
        // Validates: Requirements 5.4
        GaugeWidget(
          title: 'Загрузка диска',
          value: snapshot.diskUsage,
          unit: '%',
        ),
      ],
    );
  }

  /// Build grid of info cards for system information
  /// Validates: Requirements 6.1-6.5
  Widget _buildInfoGrid(BuildContext context) {
    // Determine number of columns based on screen size and orientation
    final crossAxisCount = Responsive.value(
      context: context,
      mobile: Responsive.isPortrait(context) ? 2 : 3,
      tablet: 3,
      desktop: 5,
    );
    
    return GridView.count(
      crossAxisCount: crossAxisCount,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: Responsive.spacing(context) * 2,
      crossAxisSpacing: Responsive.spacing(context) * 2,
      childAspectRatio: Responsive.value(
        context: context,
        mobile: 1.5,
        tablet: 1.4,
        desktop: 1.3,
      ),
      children: [
        // CPU Count
        // Validates: Requirements 6.1
        InfoCardWidgetFactory.cpuCount(
          count: snapshot.cpuCount,
        ),
        
        // Total RAM
        // Validates: Requirements 6.2
        InfoCardWidgetFactory.totalRam(
          gigabytes: snapshot.totalRamGB,
        ),
        
        // Total Disk
        // Validates: Requirements 6.3
        InfoCardWidgetFactory.totalDisk(
          gigabytes: snapshot.totalDiskGB,
        ),
        
        // Uptime
        // Validates: Requirements 6.4
        InfoCardWidgetFactory.uptime(
          duration: snapshot.uptime,
        ),
        
        // Total Swap
        // Validates: Requirements 6.5
        InfoCardWidgetFactory.totalSwap(
          gigabytes: snapshot.totalSwapGB,
        ),
      ],
    );
  }
}
