import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prometheus_mobile_monitor/features/metrics/presentation/widgets/gauge_widget.dart';

/// Widget tests for GaugeWidget
/// 
/// Validates: Requirements 5.1-5.7
void main() {
  group('GaugeWidget', () {
    testWidgets('displays title correctly', (WidgetTester tester) async {
      // Arrange
      const title = 'CPU Usage';
      const value = 50.0;

      // Act
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: GaugeWidget(
              title: title,
              value: value,
            ),
          ),
        ),
      );

      // Assert
      expect(find.text(title), findsOneWidget);
    });

    testWidgets('displays value with default unit', (WidgetTester tester) async {
      // Arrange
      const title = 'CPU Usage';
      const value = 75.5;

      // Act
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: GaugeWidget(
              title: title,
              value: value,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('75.5'), findsOneWidget);
      expect(find.text('%'), findsOneWidget);
    });

    testWidgets('displays value with custom unit', (WidgetTester tester) async {
      // Arrange
      const title = 'RAM Usage';
      const value = 8.5;
      const unit = 'GB';

      // Act
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: GaugeWidget(
              title: title,
              value: value,
              unit: unit,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('8.5'), findsOneWidget);
      expect(find.text(unit), findsOneWidget);
    });

    testWidgets('displays "Нет данных" when value is null', (WidgetTester tester) async {
      // Arrange
      const title = 'CPU Usage';

      // Act
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: GaugeWidget(
              title: title,
              value: null,
            ),
          ),
        ),
      );

      // Assert
      expect(find.text('Нет данных'), findsOneWidget);
      expect(find.byIcon(Icons.info_outline), findsOneWidget);
    });

    testWidgets('displays low value (green zone)', (WidgetTester tester) async {
      // Arrange
      const title = 'CPU Usage';
      const value = 50.0;

      // Act
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: GaugeWidget(
              title: title,
              value: value,
              enableAnimation: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('50.0'), findsOneWidget);
      expect(find.text(title), findsOneWidget);
    });

    testWidgets('displays medium value (yellow zone)', (WidgetTester tester) async {
      // Arrange
      const title = 'CPU Usage';
      const value = 80.0;

      // Act
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: GaugeWidget(
              title: title,
              value: value,
              enableAnimation: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('80.0'), findsOneWidget);
      expect(find.text(title), findsOneWidget);
    });

    testWidgets('displays high value (red zone)', (WidgetTester tester) async {
      // Arrange
      const title = 'CPU Usage';
      const value = 95.0;

      // Act
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: GaugeWidget(
              title: title,
              value: value,
              enableAnimation: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('95.0'), findsOneWidget);
      expect(find.text(title), findsOneWidget);
    });

    testWidgets('displays zero value', (WidgetTester tester) async {
      // Arrange
      const title = 'CPU Usage';
      const value = 0.0;

      // Act
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: GaugeWidget(
              title: title,
              value: value,
              enableAnimation: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('0.0'), findsOneWidget);
    });

    testWidgets('displays maximum value', (WidgetTester tester) async {
      // Arrange
      const title = 'CPU Usage';
      const value = 100.0;

      // Act
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: GaugeWidget(
              title: title,
              value: value,
              enableAnimation: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('100.0'), findsOneWidget);
    });

    testWidgets('handles animation enabled', (WidgetTester tester) async {
      // Arrange
      const title = 'CPU Usage';
      const value = 50.0;

      // Act
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: GaugeWidget(
              title: title,
              value: value,
              enableAnimation: true,
            ),
          ),
        ),
      );
      
      // Wait for animation to complete
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('50.0'), findsOneWidget);
    });

    testWidgets('handles animation disabled', (WidgetTester tester) async {
      // Arrange
      const title = 'CPU Usage';
      const value = 50.0;

      // Act
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: GaugeWidget(
              title: title,
              value: value,
              enableAnimation: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('50.0'), findsOneWidget);
    });

    testWidgets('displays decimal values correctly', (WidgetTester tester) async {
      // Arrange
      const title = 'CPU Usage';
      const value = 67.89;

      // Act
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: GaugeWidget(
              title: title,
              value: value,
              enableAnimation: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('67.9'), findsOneWidget); // Rounded to 1 decimal place
    });
  });
}
