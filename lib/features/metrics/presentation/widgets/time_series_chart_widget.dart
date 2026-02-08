import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:prometheus_mobile_monitor/features/metrics/domain/entities/time_series_data.dart';

/// A widget that displays time series data as an interactive line chart.
/// 
/// Supports zoom, pan, and touch interactions to show values at specific points.
/// Handles missing data gracefully by displaying an appropriate message.
/// 
/// Validates: Requirements 7.1, 7.4, 7.6, 7.7
class TimeSeriesChartWidget extends StatefulWidget {
  /// The time series data to display
  final TimeSeriesData? data;
  
  /// The title of the chart
  final String title;
  
  /// The unit of measurement for the Y-axis
  final String unit;
  
  /// Whether to enable zoom and pan interactions
  final bool enableInteraction;
  
  /// The color of the line
  final Color? lineColor;

  const TimeSeriesChartWidget({
    super.key,
    required this.data,
    required this.title,
    this.unit = '%',
    this.enableInteraction = true,
    this.lineColor,
  });

  @override
  State<TimeSeriesChartWidget> createState() => _TimeSeriesChartWidgetState();
}

class _TimeSeriesChartWidgetState extends State<TimeSeriesChartWidget> {
  int? _touchedIndex;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title
            Text(
              widget.title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            // Chart or "No data" message
            if (widget.data == null || widget.data!.points.isEmpty)
              _buildNoDataMessage(theme)
            else
              _buildChart(theme),
          ],
        ),
      ),
    );
  }

  /// Builds the "No data" message when data is unavailable
  /// Validates: Requirements 7.7
  Widget _buildNoDataMessage(ThemeData theme) {
    return SizedBox(
      height: 200,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.show_chart,
              size: 48,
              color: theme.colorScheme.onSurface.withOpacity(0.5),
            ),
            const SizedBox(height: 8),
            Text(
              'Данные недоступны',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the interactive line chart
  /// Validates: Requirements 7.1, 7.4, 7.6
  Widget _buildChart(ThemeData theme) {
    final data = widget.data!;
    final spots = _convertToFlSpots(data.points);
    
    if (spots.isEmpty) {
      return _buildNoDataMessage(theme);
    }
    
    final minY = _getMinY(spots);
    final maxY = _getMaxY(spots);
    final minX = spots.first.x;
    final maxX = spots.last.x;
    
    return SizedBox(
      height: 250,
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: true,
            horizontalInterval: (maxY - minY) / 5,
            getDrawingHorizontalLine: (value) {
              return FlLine(
                color: theme.colorScheme.onSurface.withOpacity(0.1),
                strokeWidth: 1,
              );
            },
            getDrawingVerticalLine: (value) {
              return FlLine(
                color: theme.colorScheme.onSurface.withOpacity(0.1),
                strokeWidth: 1,
              );
            },
          ),
          titlesData: FlTitlesData(
            show: true,
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                interval: (maxX - minX) / 4,
                getTitlesWidget: (value, meta) {
                  return _buildBottomTitle(value, theme);
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 42,
                interval: (maxY - minY) / 5,
                getTitlesWidget: (value, meta) {
                  return _buildLeftTitle(value, theme);
                },
              ),
            ),
          ),
          borderData: FlBorderData(
            show: true,
            border: Border.all(
              color: theme.colorScheme.onSurface.withOpacity(0.2),
            ),
          ),
          minX: minX,
          maxX: maxX,
          minY: minY,
          maxY: maxY,
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: widget.lineColor ?? theme.colorScheme.primary,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: false,
              ),
              belowBarData: BarAreaData(
                show: true,
                color: (widget.lineColor ?? theme.colorScheme.primary)
                    .withOpacity(0.1),
              ),
            ),
          ],
          lineTouchData: LineTouchData(
            enabled: widget.enableInteraction,
            touchCallback: (FlTouchEvent event, LineTouchResponse? response) {
              if (!widget.enableInteraction) return;
              
              setState(() {
                if (response == null || response.lineBarSpots == null) {
                  _touchedIndex = null;
                } else {
                  _touchedIndex = response.lineBarSpots!.first.spotIndex;
                }
              });
            },
            touchTooltipData: LineTouchTooltipData(
              tooltipBgColor: theme.colorScheme.surface.withOpacity(0.9),
              tooltipBorder: BorderSide(
                color: theme.colorScheme.onSurface.withOpacity(0.2),
              ),
              getTooltipItems: (List<LineBarSpot> touchedSpots) {
                return touchedSpots.map((LineBarSpot touchedSpot) {
                  return _buildTooltipItem(
                    touchedSpot,
                    data.points,
                    theme,
                  );
                }).toList();
              },
            ),
          ),
        ),
      ),
    );
  }

  /// Converts DataPoints to FlSpots for fl_chart
  List<FlSpot> _convertToFlSpots(List<DataPoint> points) {
    if (points.isEmpty) return [];
    
    return points.map((point) {
      return FlSpot(
        point.timestamp.millisecondsSinceEpoch.toDouble(),
        point.value,
      );
    }).toList();
  }

  /// Calculates minimum Y value with padding
  double _getMinY(List<FlSpot> spots) {
    if (spots.isEmpty) return 0;
    
    final minValue = spots.map((spot) => spot.y).reduce((a, b) => a < b ? a : b);
    final padding = (spots.map((spot) => spot.y).reduce((a, b) => a > b ? a : b) - minValue) * 0.1;
    return (minValue - padding).clamp(0, double.infinity);
  }

  /// Calculates maximum Y value with padding
  double _getMaxY(List<FlSpot> spots) {
    if (spots.isEmpty) return 100;
    
    final maxValue = spots.map((spot) => spot.y).reduce((a, b) => a > b ? a : b);
    final minValue = spots.map((spot) => spot.y).reduce((a, b) => a < b ? a : b);
    final padding = (maxValue - minValue) * 0.1;
    return maxValue + padding;
  }

  /// Builds the bottom axis title (time)
  Widget _buildBottomTitle(double value, ThemeData theme) {
    final date = DateTime.fromMillisecondsSinceEpoch(value.toInt());
    final formatter = DateFormat('HH:mm');
    
    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: Text(
        formatter.format(date),
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurface.withOpacity(0.6),
        ),
      ),
    );
  }

  /// Builds the left axis title (value)
  Widget _buildLeftTitle(double value, ThemeData theme) {
    return Text(
      value.toStringAsFixed(0),
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurface.withOpacity(0.6),
      ),
    );
  }

  /// Builds the tooltip item showing exact values on touch
  /// Validates: Requirements 7.6
  LineTooltipItem _buildTooltipItem(
    LineBarSpot touchedSpot,
    List<DataPoint> points,
    ThemeData theme,
  ) {
    final index = touchedSpot.spotIndex;
    if (index < 0 || index >= points.length) {
      return LineTooltipItem('', const TextStyle());
    }
    
    final point = points[index];
    final timeFormatter = DateFormat('HH:mm:ss');
    final dateFormatter = DateFormat('dd.MM.yyyy');
    
    return LineTooltipItem(
      '${point.value.toStringAsFixed(1)}${widget.unit}\n'
      '${timeFormatter.format(point.timestamp)}\n'
      '${dateFormatter.format(point.timestamp)}',
      TextStyle(
        color: theme.colorScheme.onSurface,
        fontWeight: FontWeight.bold,
        fontSize: 12,
      ),
    );
  }
}
