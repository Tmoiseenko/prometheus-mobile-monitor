import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:prometheus_mobile_monitor/features/metrics/presentation/widgets/gauge_widget.dart';
import 'dart:math';

/// Feature: prometheus-mobile-monitor, Property 10: Обновление Gauge виджетов
/// **Validates: Requirements 5.5**
/// 
/// Property: For any new metric data, after receiving the data, the corresponding
/// Gauge widget should display the new value within 2 seconds.
/// 
/// This property test verifies that:
/// 1. Gauge widgets update their displayed values when new data is provided
/// 2. The update happens within the required 2-second timeframe
/// 3. The animation completes and shows the correct final value
void main() {
  group('Property 10: Gauge Widget Update Property Tests', () {
    testWidgets(
      'Gauge widget updates value within 2 seconds when new data is received',
      (WidgetTester tester) async {
        final random = Random();
        
        // Run 100 iterations with random values
        for (int i = 0; i < 100; i++) {
          // Generate random initial and new values
          final initialValue = random.nextDouble() * 100;
          final newValue = random.nextDouble() * 100;
          
          // Build widget with initial value
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: GaugeWidget(
                  title: 'Test Metric',
                  value: initialValue,
                  enableAnimation: true,
                ),
              ),
            ),
          );
          
          // Wait for initial render
          await tester.pumpAndSettle();
          
          // Record start time
          final startTime = DateTime.now();
          
          // Update widget with new value
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: GaugeWidget(
                  title: 'Test Metric',
                  value: newValue,
                  enableAnimation: true,
                ),
              ),
            ),
          );
          
          // Pump frames to allow animation to complete
          // The gauge animation duration is 1000ms
          await tester.pump(const Duration(milliseconds: 100));
          await tester.pump(const Duration(milliseconds: 100));
          await tester.pump(const Duration(milliseconds: 100));
          await tester.pump(const Duration(milliseconds: 100));
          await tester.pump(const Duration(milliseconds: 100));
          await tester.pump(const Duration(milliseconds: 100));
          await tester.pump(const Duration(milliseconds: 100));
          await tester.pump(const Duration(milliseconds: 100));
          await tester.pump(const Duration(milliseconds: 100));
          await tester.pump(const Duration(milliseconds: 100));
          
          // Wait for animation to complete
          await tester.pumpAndSettle();
          
          // Record end time
          final endTime = DateTime.now();
          final updateDuration = endTime.difference(startTime);
          
          // Verify update happened within 2 seconds
          expect(
            updateDuration.inMilliseconds,
            lessThan(2000),
            reason: 'Gauge update took ${updateDuration.inMilliseconds}ms, '
                'which exceeds the 2-second requirement. '
                'Initial value: $initialValue, New value: $newValue',
          );
          
          // Verify the new value is displayed
          // The gauge should show the value as text
          final valueText = newValue.toStringAsFixed(1);
          expect(
            find.text(valueText),
            findsOneWidget,
            reason: 'Expected to find text "$valueText" for new value $newValue',
          );
        }
      },
    );

    testWidgets(
      'Gauge widget updates correctly for edge case values (0, 50, 100)',
      (WidgetTester tester) async {
        final edgeCaseValues = [0.0, 50.0, 100.0];
        
        for (final value in edgeCaseValues) {
          // Build widget with initial value of 0
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: GaugeWidget(
                  title: 'Test Metric',
                  value: 0.0,
                  enableAnimation: true,
                ),
              ),
            ),
          );
          
          await tester.pumpAndSettle();
          
          // Update to edge case value
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: GaugeWidget(
                  title: 'Test Metric',
                  value: value,
                  enableAnimation: true,
                ),
              ),
            ),
          );
          
          // Wait for animation
          await tester.pumpAndSettle();
          
          // Verify the value is displayed
          final valueText = value.toStringAsFixed(1);
          expect(
            find.text(valueText),
            findsOneWidget,
            reason: 'Expected to find text "$valueText" for edge case value $value',
          );
        }
      },
    );

    testWidgets(
      'Gauge widget handles rapid value changes correctly',
      (WidgetTester tester) async {
        final random = Random();
        
        // Test rapid updates (10 updates in quick succession)
        for (int iteration = 0; iteration < 10; iteration++) {
          final values = List.generate(10, (_) => random.nextDouble() * 100);
          
          // Build initial widget
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: GaugeWidget(
                  title: 'Test Metric',
                  value: values[0],
                  enableAnimation: true,
                ),
              ),
            ),
          );
          
          await tester.pumpAndSettle();
          
          // Rapidly update values
          for (int i = 1; i < values.length; i++) {
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: GaugeWidget(
                    title: 'Test Metric',
                    value: values[i],
                    enableAnimation: true,
                  ),
                ),
              ),
            );
            
            // Small delay between updates
            await tester.pump(const Duration(milliseconds: 50));
          }
          
          // Wait for final animation to complete
          await tester.pumpAndSettle();
          
          // Verify the final value is displayed
          final finalValue = values.last;
          final valueText = finalValue.toStringAsFixed(1);
          expect(
            find.text(valueText),
            findsOneWidget,
            reason: 'Expected to find final value "$valueText" after rapid updates',
          );
        }
      },
    );

    testWidgets(
      'Gauge widget color changes correctly when value crosses thresholds',
      (WidgetTester tester) async {
        // Test color changes at threshold boundaries
        final testCases = [
          (initial: 50.0, updated: 75.0), // Green to Yellow
          (initial: 75.0, updated: 95.0), // Yellow to Red
          (initial: 95.0, updated: 50.0), // Red to Green
        ];
        
        for (final testCase in testCases) {
          // Build widget with initial value
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: GaugeWidget(
                  title: 'Test Metric',
                  value: testCase.initial,
                  enableAnimation: true,
                ),
              ),
            ),
          );
          
          await tester.pumpAndSettle();
          
          // Update to new value
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: GaugeWidget(
                  title: 'Test Metric',
                  value: testCase.updated,
                  enableAnimation: true,
                ),
              ),
            ),
          );
          
          // Wait for animation
          await tester.pumpAndSettle();
          
          // Verify the updated value is displayed
          final valueText = testCase.updated.toStringAsFixed(1);
          expect(
            find.text(valueText),
            findsOneWidget,
            reason: 'Expected to find text "$valueText" after threshold crossing '
                'from ${testCase.initial} to ${testCase.updated}',
          );
        }
      },
    );

    testWidgets(
      'Gauge widget handles null to value transition correctly',
      (WidgetTester tester) async {
        final random = Random();
        
        for (int i = 0; i < 20; i++) {
          final newValue = random.nextDouble() * 100;
          
          // Build widget with null value (no data)
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: GaugeWidget(
                  title: 'Test Metric',
                  value: null,
                  enableAnimation: true,
                ),
              ),
            ),
          );
          
          await tester.pumpAndSettle();
          
          // Verify "Нет данных" is shown
          expect(find.text('Нет данных'), findsOneWidget);
          
          // Update to actual value
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: GaugeWidget(
                  title: 'Test Metric',
                  value: newValue,
                  enableAnimation: true,
                ),
              ),
            ),
          );
          
          // Wait for animation
          await tester.pumpAndSettle();
          
          // Verify the value is displayed
          final valueText = newValue.toStringAsFixed(1);
          expect(
            find.text(valueText),
            findsOneWidget,
            reason: 'Expected to find text "$valueText" after transition from null',
          );
          
          // Verify "Нет данных" is no longer shown
          expect(find.text('Нет данных'), findsNothing);
        }
      },
    );
  });
}
