import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:faker/faker.dart';
import 'package:prometheus_mobile_monitor/features/metrics/domain/entities/time_series_data.dart';
import 'package:prometheus_mobile_monitor/features/metrics/presentation/widgets/time_series_chart_widget.dart';

void main() {
  group('Property Test: Time Series Chart Display', () {
    final faker = Faker();
    final random = Random();

    // Feature: prometheus-mobile-monitor, Property 14: Отображение графика временного ряда
    // **Validates: Requirements 7.1, 7.4**
    testWidgets(
      'for any selected metric with time series data, '
      'the chart widget should display the data correctly',
      (WidgetTester tester) async {
        // Run property test 100+ times with different data
        for (int i = 0; i < 100; i++) {
          // Generate random metric name
          final metricNames = ['CPU Usage', 'RAM Usage', 'Swap Usage', 'Disk Usage'];
          final metricName = metricNames[random.nextInt(metricNames.length)];

          // Generate random number of data points (10-100)
          final numPoints = random.nextInt(91) + 10;

          // Generate random time series data
          final now = DateTime.now();
          final period = Duration(hours: random.nextInt(24) + 1);
          final startTime = now.subtract(period);

          final points = List.generate(numPoints, (index) {
            final timestamp = startTime.add(
              Duration(seconds: (period.inSeconds * index) ~/ numPoints),
            );
            final value = random.nextDouble() * 100;

            return DataPoint(
              timestamp: timestamp,
              value: value,
            );
          });

          final timeSeriesData = TimeSeriesData(
            metricName: metricName.toLowerCase().replaceAll(' ', '_'),
            points: points,
          );

          // Build the widget
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: TimeSeriesChartWidget(
                  data: timeSeriesData,
                  title: metricName,
                  unit: '%',
                ),
              ),
            ),
          );

          // Wait for the widget to build
          await tester.pumpAndSettle();

          // Verify the chart widget is displayed
          expect(
            find.byType(TimeSeriesChartWidget),
            findsOneWidget,
            reason: 'Iteration $i: Chart widget should be displayed',
          );

          // Verify the title is displayed
          expect(
            find.text(metricName),
            findsOneWidget,
            reason: 'Iteration $i: Chart title should be displayed',
          );

          // Verify the chart is displayed (not the "No data" message)
          expect(
            find.text('Данные недоступны'),
            findsNothing,
            reason: 'Iteration $i: Should not show "No data" message when data is available',
          );

          // Verify the Card widget is present (chart container)
          expect(
            find.byType(Card),
            findsOneWidget,
            reason: 'Iteration $i: Chart should be in a Card widget',
          );
        }
      },
    );

    // Property: Chart should handle empty data gracefully
    testWidgets(
      'for any metric with no data points, '
      'the chart should display a "No data" message',
      (WidgetTester tester) async {
        for (int i = 0; i < 20; i++) {
          final metricName = faker.lorem.words(2).join(' ');

          // Create time series data with no points
          final timeSeriesData = TimeSeriesData(
            metricName: metricName.toLowerCase().replaceAll(' ', '_'),
            points: [],
          );

          // Build the widget
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: TimeSeriesChartWidget(
                  data: timeSeriesData,
                  title: metricName,
                  unit: '%',
                ),
              ),
            ),
          );

          await tester.pumpAndSettle();

          // Verify the "No data" message is displayed
          expect(
            find.text('Данные недоступны'),
            findsOneWidget,
            reason: 'Iteration $i: Should show "No data" message when no data points',
          );

          // Verify the title is still displayed
          expect(
            find.text(metricName),
            findsOneWidget,
            reason: 'Iteration $i: Chart title should still be displayed',
          );
        }
      },
    );

    // Property: Chart should handle null data gracefully
    testWidgets(
      'for any metric with null data, '
      'the chart should display a "No data" message',
      (WidgetTester tester) async {
        for (int i = 0; i < 20; i++) {
          final metricName = faker.lorem.words(2).join(' ');

          // Build the widget with null data
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: TimeSeriesChartWidget(
                  data: null,
                  title: metricName,
                  unit: '%',
                ),
              ),
            ),
          );

          await tester.pumpAndSettle();

          // Verify the "No data" message is displayed
          expect(
            find.text('Данные недоступны'),
            findsOneWidget,
            reason: 'Iteration $i: Should show "No data" message when data is null',
          );

          // Verify the title is still displayed
          expect(
            find.text(metricName),
            findsOneWidget,
            reason: 'Iteration $i: Chart title should still be displayed',
          );
        }
      },
    );

    // Property: Chart should display with different units
    testWidgets(
      'for any metric with different units, '
      'the chart should display correctly',
      (WidgetTester tester) async {
        final units = ['%', 'GB', 'MB', 'KB', 'ms', 's'];

        for (int i = 0; i < units.length * 5; i++) {
          final unit = units[i % units.length];
          final metricName = faker.lorem.words(2).join(' ');

          // Generate random data points
          final numPoints = random.nextInt(20) + 5;
          final now = DateTime.now();
          final points = List.generate(numPoints, (index) {
            return DataPoint(
              timestamp: now.subtract(Duration(minutes: numPoints - index)),
              value: random.nextDouble() * 100,
            );
          });

          final timeSeriesData = TimeSeriesData(
            metricName: metricName.toLowerCase().replaceAll(' ', '_'),
            points: points,
          );

          // Build the widget with specific unit
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: TimeSeriesChartWidget(
                  data: timeSeriesData,
                  title: metricName,
                  unit: unit,
                ),
              ),
            ),
          );

          await tester.pumpAndSettle();

          // Verify the chart is displayed
          expect(
            find.byType(TimeSeriesChartWidget),
            findsOneWidget,
            reason: 'Iteration $i: Chart should be displayed with unit $unit',
          );

          // Verify the title is displayed
          expect(
            find.text(metricName),
            findsOneWidget,
            reason: 'Iteration $i: Chart title should be displayed',
          );
        }
      },
    );

    // Property: Chart should handle single data point
    testWidgets(
      'for any metric with a single data point, '
      'the chart should display correctly',
      (WidgetTester tester) async {
        for (int i = 0; i < 20; i++) {
          final metricName = faker.lorem.words(2).join(' ');
          final value = random.nextDouble() * 100;

          // Create time series data with single point
          final timeSeriesData = TimeSeriesData(
            metricName: metricName.toLowerCase().replaceAll(' ', '_'),
            points: [
              DataPoint(
                timestamp: DateTime.now(),
                value: value,
              ),
            ],
          );

          // Build the widget
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: TimeSeriesChartWidget(
                  data: timeSeriesData,
                  title: metricName,
                  unit: '%',
                ),
              ),
            ),
          );

          await tester.pumpAndSettle();

          // Verify the chart is displayed (not "No data" message)
          expect(
            find.text('Данные недоступны'),
            findsNothing,
            reason: 'Iteration $i: Should not show "No data" with single point',
          );

          // Verify the title is displayed
          expect(
            find.text(metricName),
            findsOneWidget,
            reason: 'Iteration $i: Chart title should be displayed',
          );
        }
      },
    );

    // Property: Chart should handle very large datasets
    testWidgets(
      'for any metric with a large number of data points (>1000), '
      'the chart should display without errors',
      (WidgetTester tester) async {
        for (int i = 0; i < 10; i++) {
          final metricName = faker.lorem.words(2).join(' ');

          // Generate large dataset (1000-2000 points)
          final numPoints = random.nextInt(1001) + 1000;
          final now = DateTime.now();
          final period = Duration(days: 7);
          final startTime = now.subtract(period);

          final points = List.generate(numPoints, (index) {
            final timestamp = startTime.add(
              Duration(seconds: (period.inSeconds * index) ~/ numPoints),
            );
            final value = random.nextDouble() * 100;

            return DataPoint(
              timestamp: timestamp,
              value: value,
            );
          });

          final timeSeriesData = TimeSeriesData(
            metricName: metricName.toLowerCase().replaceAll(' ', '_'),
            points: points,
          );

          // Build the widget
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: TimeSeriesChartWidget(
                  data: timeSeriesData,
                  title: metricName,
                  unit: '%',
                ),
              ),
            ),
          );

          // Wait for the widget to build (may take longer with large dataset)
          await tester.pumpAndSettle(const Duration(seconds: 5));

          // Verify the chart is displayed
          expect(
            find.byType(TimeSeriesChartWidget),
            findsOneWidget,
            reason: 'Iteration $i: Chart should handle large dataset ($numPoints points)',
          );

          // Verify no error messages
          expect(
            find.text('Данные недоступны'),
            findsNothing,
            reason: 'Iteration $i: Should not show error with large dataset',
          );
        }
      },
    );

    // Property: Chart should handle extreme values
    testWidgets(
      'for any metric with extreme values (very high or very low), '
      'the chart should display correctly',
      (WidgetTester tester) async {
        for (int i = 0; i < 20; i++) {
          final metricName = faker.lorem.words(2).join(' ');

          // Generate data with extreme values
          final numPoints = random.nextInt(20) + 10;
          final now = DateTime.now();
          
          final points = List.generate(numPoints, (index) {
            // Mix of very high and very low values
            final value = index % 2 == 0
                ? random.nextDouble() * 10000 // Very high
                : random.nextDouble() * 0.01; // Very low

            return DataPoint(
              timestamp: now.subtract(Duration(minutes: numPoints - index)),
              value: value,
            );
          });

          final timeSeriesData = TimeSeriesData(
            metricName: metricName.toLowerCase().replaceAll(' ', '_'),
            points: points,
          );

          // Build the widget
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: TimeSeriesChartWidget(
                  data: timeSeriesData,
                  title: metricName,
                  unit: '%',
                ),
              ),
            ),
          );

          await tester.pumpAndSettle();

          // Verify the chart is displayed
          expect(
            find.byType(TimeSeriesChartWidget),
            findsOneWidget,
            reason: 'Iteration $i: Chart should handle extreme values',
          );

          // Verify no error messages
          expect(
            find.text('Данные недоступны'),
            findsNothing,
            reason: 'Iteration $i: Should not show error with extreme values',
          );
        }
      },
    );
  });
}
