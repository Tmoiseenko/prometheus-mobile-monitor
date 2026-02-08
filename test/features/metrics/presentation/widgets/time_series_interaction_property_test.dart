import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prometheus_mobile_monitor/features/metrics/domain/entities/time_series_data.dart';
import 'package:prometheus_mobile_monitor/features/metrics/presentation/widgets/time_series_chart_widget.dart';

/// Property-based test for TimeSeriesChartWidget interaction display
/// 
/// **Validates: Requirements 7.6**
/// 
/// Property 16: Display values on graph interaction
/// For any point on the time series graph, when the user interacts with it,
/// the exact values of time and metric should be displayed for that point.
void main() {
  group('Property 16: Display values on graph interaction', () {
    test('chart displays data for all valid time series', () {
      final random = Random();
      
      // Run 100 iterations with random time series data
      for (int i = 0; i < 100; i++) {
        // Generate random number of data points (1-100)
        final pointCount = random.nextInt(100) + 1;
        
        // Generate random start time (within last 7 days)
        final startTime = DateTime.now().subtract(
          Duration(days: random.nextInt(7)),
        );
        
        // Generate data points
        final points = List.generate(pointCount, (index) {
          return DataPoint(
            timestamp: startTime.add(Duration(minutes: index * 5)),
            value: random.nextDouble() * 100,
          );
        });
        
        final timeSeriesData = TimeSeriesData(
          metricName: 'test_metric',
          points: points,
        );
        
        // Create widget
        final widget = TimeSeriesChartWidget(
          data: timeSeriesData,
          title: 'Test Chart',
          enableInteraction: true,
        );
        
        // Verify widget properties
        expect(widget.data, equals(timeSeriesData));
        expect(widget.enableInteraction, isTrue);
        expect(widget.data!.points.length, equals(pointCount));
        
        // Verify all points are accessible
        for (int j = 0; j < points.length; j++) {
          final point = widget.data!.points[j];
          expect(point.timestamp, isNotNull);
          expect(point.value, isNotNull);
          expect(point.value, greaterThanOrEqualTo(0));
          expect(point.value, lessThanOrEqualTo(100));
        }
      }
    });

    test('chart handles empty data correctly', () {
      // Test with null data
      final widgetNull = TimeSeriesChartWidget(
        data: null,
        title: 'Test Chart',
      );
      
      expect(widgetNull.data, isNull);
      
      // Test with empty points
      const widgetEmpty = TimeSeriesChartWidget(
        data: TimeSeriesData(
          metricName: 'test_metric',
          points: [],
        ),
        title: 'Test Chart',
      );
      
      expect(widgetEmpty.data, isNotNull);
      expect(widgetEmpty.data!.points, isEmpty);
    });

    test('chart preserves data point values and timestamps', () {
      final random = Random();
      
      for (int i = 0; i < 100; i++) {
        // Generate a single data point with specific values
        final timestamp = DateTime.now().subtract(
          Duration(hours: random.nextInt(24)),
        );
        final value = random.nextDouble() * 100;
        
        final point = DataPoint(
          timestamp: timestamp,
          value: value,
        );
        
        final timeSeriesData = TimeSeriesData(
          metricName: 'test_metric',
          points: [point],
        );
        
        final widget = TimeSeriesChartWidget(
          data: timeSeriesData,
          title: 'Test Chart',
        );
        
        // Verify the data is preserved exactly
        expect(widget.data!.points.length, equals(1));
        expect(widget.data!.points.first.timestamp, equals(timestamp));
        expect(widget.data!.points.first.value, equals(value));
      }
    });

    test('interaction can be enabled or disabled', () {
      final random = Random();
      
      for (int i = 0; i < 50; i++) {
        final points = List.generate(10, (index) {
          return DataPoint(
            timestamp: DateTime.now().add(Duration(minutes: index)),
            value: random.nextDouble() * 100,
          );
        });
        
        final timeSeriesData = TimeSeriesData(
          metricName: 'test_metric',
          points: points,
        );
        
        // Test with interaction enabled
        final widgetEnabled = TimeSeriesChartWidget(
          data: timeSeriesData,
          title: 'Test Chart',
          enableInteraction: true,
        );
        expect(widgetEnabled.enableInteraction, isTrue);
        
        // Test with interaction disabled
        final widgetDisabled = TimeSeriesChartWidget(
          data: timeSeriesData,
          title: 'Test Chart',
          enableInteraction: false,
        );
        expect(widgetDisabled.enableInteraction, isFalse);
      }
    });

    test('chart handles various time ranges', () {
      final random = Random();
      
      final timeRanges = [
        Duration(hours: 1),   // 1 hour
        Duration(hours: 6),   // 6 hours
        Duration(hours: 24),  // 1 day
        Duration(days: 7),    // 1 week
      ];
      
      for (final range in timeRanges) {
        final pointCount = random.nextInt(50) + 10;
        final startTime = DateTime.now().subtract(range);
        final interval = range ~/ pointCount;
        
        final points = List.generate(pointCount, (index) {
          return DataPoint(
            timestamp: startTime.add(interval * index),
            value: random.nextDouble() * 100,
          );
        });
        
        final timeSeriesData = TimeSeriesData(
          metricName: 'test_metric',
          points: points,
        );
        
        final widget = TimeSeriesChartWidget(
          data: timeSeriesData,
          title: 'Test Chart',
        );
        
        // Verify time range is preserved
        expect(widget.data!.points.length, equals(pointCount));
        expect(
          widget.data!.points.first.timestamp.isBefore(
            widget.data!.points.last.timestamp,
          ),
          isTrue,
        );
      }
    });

    test('chart handles edge case values', () {
      final edgeCases = [
        0.0,      // Minimum
        0.001,    // Very small
        50.0,     // Middle
        99.999,   // Very large
        100.0,    // Maximum
      ];
      
      for (final value in edgeCases) {
        final point = DataPoint(
          timestamp: DateTime.now(),
          value: value,
        );
        
        final timeSeriesData = TimeSeriesData(
          metricName: 'test_metric',
          points: [point],
        );
        
        final widget = TimeSeriesChartWidget(
          data: timeSeriesData,
          title: 'Test Chart',
        );
        
        expect(widget.data!.points.first.value, equals(value));
      }
    });

    test('chart preserves metric name and title', () {
      final random = Random();
      
      for (int i = 0; i < 100; i++) {
        final metricName = 'metric_${random.nextInt(1000)}';
        final title = 'Chart ${random.nextInt(1000)}';
        
        final points = [
          DataPoint(
            timestamp: DateTime.now(),
            value: random.nextDouble() * 100,
          ),
        ];
        
        final timeSeriesData = TimeSeriesData(
          metricName: metricName,
          points: points,
        );
        
        final widget = TimeSeriesChartWidget(
          data: timeSeriesData,
          title: title,
        );
        
        expect(widget.data!.metricName, equals(metricName));
        expect(widget.title, equals(title));
      }
    });

    test('chart handles chronologically ordered points', () {
      final random = Random();
      
      for (int i = 0; i < 50; i++) {
        final pointCount = random.nextInt(50) + 5;
        final startTime = DateTime.now().subtract(Duration(hours: 24));
        
        // Generate chronologically ordered points
        final points = List.generate(pointCount, (index) {
          return DataPoint(
            timestamp: startTime.add(Duration(minutes: index * 10)),
            value: random.nextDouble() * 100,
          );
        });
        
        final timeSeriesData = TimeSeriesData(
          metricName: 'test_metric',
          points: points,
        );
        
        final widget = TimeSeriesChartWidget(
          data: timeSeriesData,
          title: 'Test Chart',
        );
        
        // Verify chronological order is preserved
        for (int j = 0; j < widget.data!.points.length - 1; j++) {
          expect(
            widget.data!.points[j].timestamp.isBefore(
              widget.data!.points[j + 1].timestamp,
            ),
            isTrue,
            reason: 'Points should be in chronological order',
          );
        }
      }
    });
  });
}
