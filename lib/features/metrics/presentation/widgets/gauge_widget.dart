import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_gauges/gauges.dart';

/// A widget that displays a metric value as a circular gauge with color indication.
/// 
/// The gauge uses color coding to indicate the severity of the metric value:
/// - Green: value < 70%
/// - Yellow: 70% <= value < 90%
/// - Red: value >= 90%
/// 
/// Validates: Requirements 5.1-5.7
class GaugeWidget extends StatelessWidget {
  /// The title of the metric being displayed
  final String title;
  
  /// The current value of the metric (0-100)
  /// If null, displays "Нет данных" (No data)
  final double? value;
  
  /// The unit of measurement (e.g., "%", "GB")
  final String unit;
  
  /// Whether to animate value changes
  final bool enableAnimation;

  const GaugeWidget({
    super.key,
    required this.title,
    required this.value,
    this.unit = '%',
    this.enableAnimation = true,
  });

  /// Determines the color based on the value
  /// Green: < 70%, Yellow: 70-90%, Red: > 90%
  /// Validates: Requirements 5.7
  Color _getColorForValue(double value) {
    if (value < 70) {
      return Colors.green;
    } else if (value < 90) {
      return Colors.orange;
    } else {
      return Colors.red;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Title
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            
            // Gauge or "No data" indicator
            if (value == null)
              _buildNoDataIndicator(theme)
            else
              _buildGauge(value!, theme),
          ],
        ),
      ),
    );
  }

  /// Builds the "No data" indicator when value is null
  /// Validates: Requirements 5.6
  Widget _buildNoDataIndicator(ThemeData theme) {
    return SizedBox(
      height: 150,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.info_outline,
              size: 48,
              color: theme.colorScheme.onSurface.withOpacity(0.5),
            ),
            const SizedBox(height: 8),
            Text(
              'Нет данных',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the circular gauge with the metric value
  /// Validates: Requirements 5.1-5.5, 5.7
  Widget _buildGauge(double value, ThemeData theme) {
    final color = _getColorForValue(value);
    
    return SizedBox(
      height: 150,
      child: SfRadialGauge(
        enableLoadingAnimation: enableAnimation,
        animationDuration: 1000,
        axes: <RadialAxis>[
          RadialAxis(
            minimum: 0,
            maximum: 100,
            showLabels: false,
            showTicks: false,
            axisLineStyle: AxisLineStyle(
              thickness: 0.2,
              cornerStyle: CornerStyle.bothCurve,
              color: theme.colorScheme.onSurface.withOpacity(0.1),
              thicknessUnit: GaugeSizeUnit.factor,
            ),
            pointers: <GaugePointer>[
              RangePointer(
                value: value,
                cornerStyle: CornerStyle.bothCurve,
                width: 0.2,
                sizeUnit: GaugeSizeUnit.factor,
                color: color,
                enableAnimation: enableAnimation,
                animationDuration: 1000,
                animationType: AnimationType.ease,
              ),
            ],
            annotations: <GaugeAnnotation>[
              GaugeAnnotation(
                positionFactor: 0.1,
                angle: 90,
                widget: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      value.toStringAsFixed(1),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                    Text(
                      unit,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
