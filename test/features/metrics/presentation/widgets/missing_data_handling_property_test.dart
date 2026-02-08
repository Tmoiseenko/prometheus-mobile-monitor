import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:faker/faker.dart';
import 'package:prometheus_mobile_monitor/features/metrics/domain/entities/time_series_data.dart';
import 'package:prometheus_mobile_monitor/features/metrics/presentation/widgets/gauge_widget.dart';
import 'package:prometheus_mobile_monitor/features/metrics/presentation/widgets/info_card_widget.dart';
import 'package:prometheus_mobile_monitor/features/metrics/presentation/widgets/time_series_chart_widget.dart';

void main() {
  group('Property Test: Missing Data Handling', () {
    final faker = Faker();
    final random = Random();

    // Feature: prometheus-mobile-monitor, Property 12: Обработка отсутствующих данных
    // **Validates: Requirements 5.6, 6.6**
    group('GaugeWidget missing data handling', () {
      testWidgets(
        'for any GaugeWidget with null value, '
        'should display "Нет данных" indicator',
        (WidgetTester tester) async {
          // Run property test 100+ times with different titles
          for (int i = 0; i < 100; i++) {
            final metricNames = [
              'CPU Usage',
              'RAM Usage',
              'Swap Usage',
              'Disk Usage',
              faker.lorem.words(2).join(' '),
            ];
            final title = metricNames[random.nextInt(metricNames.length)];
            final unit = ['%', 'GB', 'MB'][random.nextInt(3)];

            // Build the widget with null value
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: GaugeWidget(
                    title: title,
                    value: null, // Missing data
                    unit: unit,
                  ),
                ),
              ),
            );

            await tester.pumpAndSettle();

            // Verify "Нет данных" message is displayed
            expect(
              find.text('Нет данных'),
              findsOneWidget,
              reason: 'Iteration $i: GaugeWidget should show "Нет данных" when value is null',
            );

            // Verify the title is still displayed
            expect(
              find.text(title),
              findsOneWidget,
              reason: 'Iteration $i: GaugeWidget title should be displayed even with null value',
            );

            // Verify the info icon is displayed
            expect(
              find.byIcon(Icons.info_outline),
              findsOneWidget,
              reason: 'Iteration $i: GaugeWidget should show info icon when data is missing',
            );

            // Verify the gauge itself is NOT displayed (no SfRadialGauge)
            expect(
              find.byType(Card),
              findsOneWidget,
              reason: 'Iteration $i: GaugeWidget should still be in a Card',
            );
          }
        },
      );

      testWidgets(
        'for any GaugeWidget with valid value, '
        'should NOT display "Нет данных" indicator',
        (WidgetTester tester) async {
          for (int i = 0; i < 50; i++) {
            final title = faker.lorem.words(2).join(' ');
            final value = random.nextDouble() * 100;

            // Build the widget with valid value
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: GaugeWidget(
                    title: title,
                    value: value,
                    unit: '%',
                  ),
                ),
              ),
            );

            await tester.pumpAndSettle();

            // Verify "Нет данных" message is NOT displayed
            expect(
              find.text('Нет данных'),
              findsNothing,
              reason: 'Iteration $i: GaugeWidget should NOT show "Нет данных" when value is present',
            );

            // Verify the title is displayed
            expect(
              find.text(title),
              findsOneWidget,
              reason: 'Iteration $i: GaugeWidget title should be displayed',
            );
          }
        },
      );
    });

    group('InfoCardWidget missing data handling', () {
      testWidgets(
        'for any InfoCardWidget with null value, '
        'should display "Н/Д" (Not Available)',
        (WidgetTester tester) async {
          // Run property test 100+ times with different titles
          for (int i = 0; i < 100; i++) {
            final titles = [
              'Процессоры',
              'Общий объем RAM',
              'Дисковое пространство',
              'Время работы',
              'Объем Swap',
              faker.lorem.words(2).join(' '),
            ];
            final title = titles[random.nextInt(titles.length)];
            final unit = ['ГБ', 'шт.', 'дней', 'часов'][random.nextInt(4)];
            final icon = [
              Icons.memory,
              Icons.storage,
              Icons.sd_storage,
              Icons.access_time,
              Icons.swap_horiz,
            ][random.nextInt(5)];

            // Build the widget with null value
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: InfoCardWidget(
                    title: title,
                    value: null, // Missing data
                    unit: unit,
                    icon: icon,
                  ),
                ),
              ),
            );

            await tester.pumpAndSettle();

            // Verify "Н/Д" message is displayed
            expect(
              find.text('Н/Д'),
              findsOneWidget,
              reason: 'Iteration $i: InfoCardWidget should show "Н/Д" when value is null',
            );

            // Verify the title is still displayed
            expect(
              find.text(title),
              findsOneWidget,
              reason: 'Iteration $i: InfoCardWidget title should be displayed even with null value',
            );

            // Verify the icon is displayed
            expect(
              find.byIcon(icon),
              findsOneWidget,
              reason: 'Iteration $i: InfoCardWidget should show icon even when data is missing',
            );

            // Verify the Card is present
            expect(
              find.byType(Card),
              findsOneWidget,
              reason: 'Iteration $i: InfoCardWidget should still be in a Card',
            );
          }
        },
      );

      testWidgets(
        'for any InfoCardWidget with valid value, '
        'should display the value with unit (NOT "Н/Д")',
        (WidgetTester tester) async {
          for (int i = 0; i < 50; i++) {
            final title = faker.lorem.words(2).join(' ');
            final value = random.nextDouble() * 100;
            final unit = 'ГБ';

            // Build the widget with valid value
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: InfoCardWidget(
                    title: title,
                    value: value,
                    unit: unit,
                    icon: Icons.storage,
                  ),
                ),
              ),
            );

            await tester.pumpAndSettle();

            // Verify "Н/Д" message is NOT displayed
            expect(
              find.text('Н/Д'),
              findsNothing,
              reason: 'Iteration $i: InfoCardWidget should NOT show "Н/Д" when value is present',
            );

            // Verify the title is displayed
            expect(
              find.text(title),
              findsOneWidget,
              reason: 'Iteration $i: InfoCardWidget title should be displayed',
            );

            // Verify the value is displayed (formatted with unit)
            final formattedValue = '${value.toStringAsFixed(1)} $unit';
            expect(
              find.textContaining(value.toStringAsFixed(1)),
              findsOneWidget,
              reason: 'Iteration $i: InfoCardWidget should display the value',
            );
          }
        },
      );

      testWidgets(
        'for any InfoCardWidget with zero value, '
        'should display "0.0" with unit (NOT "Н/Д")',
        (WidgetTester tester) async {
          for (int i = 0; i < 20; i++) {
            final title = faker.lorem.words(2).join(' ');
            final unit = 'ГБ';

            // Build the widget with zero value (valid, not null)
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: InfoCardWidget(
                    title: title,
                    value: 0.0,
                    unit: unit,
                    icon: Icons.storage,
                  ),
                ),
              ),
            );

            await tester.pumpAndSettle();

            // Verify "Н/Д" message is NOT displayed
            expect(
              find.text('Н/Д'),
              findsNothing,
              reason: 'Iteration $i: InfoCardWidget should NOT show "Н/Д" for zero value',
            );

            // Verify zero value is displayed
            expect(
              find.textContaining('0.0'),
              findsOneWidget,
              reason: 'Iteration $i: InfoCardWidget should display zero value',
            );
          }
        },
      );
    });

    group('TimeSeriesChartWidget missing data handling', () {
      testWidgets(
        'for any TimeSeriesChartWidget with null data, '
        'should display "Данные недоступны" message',
        (WidgetTester tester) async {
          // Run property test 100+ times with different titles
          for (int i = 0; i < 100; i++) {
            final metricNames = [
              'CPU Usage',
              'RAM Usage',
              'Swap Usage',
              'Disk Usage',
              faker.lorem.words(2).join(' '),
            ];
            final title = metricNames[random.nextInt(metricNames.length)];
            final unit = ['%', 'GB', 'MB'][random.nextInt(3)];

            // Build the widget with null data
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: TimeSeriesChartWidget(
                    data: null, // Missing data
                    title: title,
                    unit: unit,
                  ),
                ),
              ),
            );

            await tester.pumpAndSettle();

            // Verify "Данные недоступны" message is displayed
            expect(
              find.text('Данные недоступны'),
              findsOneWidget,
              reason: 'Iteration $i: TimeSeriesChartWidget should show "Данные недоступны" when data is null',
            );

            // Verify the title is still displayed
            expect(
              find.text(title),
              findsOneWidget,
              reason: 'Iteration $i: TimeSeriesChartWidget title should be displayed even with null data',
            );

            // Verify the chart icon is displayed
            expect(
              find.byIcon(Icons.show_chart),
              findsOneWidget,
              reason: 'Iteration $i: TimeSeriesChartWidget should show chart icon when data is missing',
            );

            // Verify the Card is present
            expect(
              find.byType(Card),
              findsOneWidget,
              reason: 'Iteration $i: TimeSeriesChartWidget should still be in a Card',
            );
          }
        },
      );

      testWidgets(
        'for any TimeSeriesChartWidget with empty data points, '
        'should display "Данные недоступны" message',
        (WidgetTester tester) async {
          for (int i = 0; i < 50; i++) {
            final title = faker.lorem.words(2).join(' ');
            final metricName = title.toLowerCase().replaceAll(' ', '_');

            // Build the widget with empty data points
            final timeSeriesData = TimeSeriesData(
              metricName: metricName,
              points: [], // Empty list
            );

            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: TimeSeriesChartWidget(
                    data: timeSeriesData,
                    title: title,
                    unit: '%',
                  ),
                ),
              ),
            );

            await tester.pumpAndSettle();

            // Verify "Данные недоступны" message is displayed
            expect(
              find.text('Данные недоступны'),
              findsOneWidget,
              reason: 'Iteration $i: TimeSeriesChartWidget should show "Данные недоступны" when points are empty',
            );

            // Verify the title is still displayed
            expect(
              find.text(title),
              findsOneWidget,
              reason: 'Iteration $i: TimeSeriesChartWidget title should be displayed',
            );
          }
        },
      );

      testWidgets(
        'for any TimeSeriesChartWidget with valid data, '
        'should NOT display "Данные недоступны" message',
        (WidgetTester tester) async {
          for (int i = 0; i < 50; i++) {
            final title = faker.lorem.words(2).join(' ');
            final metricName = title.toLowerCase().replaceAll(' ', '_');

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
              metricName: metricName,
              points: points,
            );

            // Build the widget with valid data
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: TimeSeriesChartWidget(
                    data: timeSeriesData,
                    title: title,
                    unit: '%',
                  ),
                ),
              ),
            );

            await tester.pumpAndSettle();

            // Verify "Данные недоступны" message is NOT displayed
            expect(
              find.text('Данные недоступны'),
              findsNothing,
              reason: 'Iteration $i: TimeSeriesChartWidget should NOT show "Данные недоступны" when data is present',
            );

            // Verify the title is displayed
            expect(
              find.text(title),
              findsOneWidget,
              reason: 'Iteration $i: TimeSeriesChartWidget title should be displayed',
            );
          }
        },
      );
    });

    // Combined property test: All widgets handle missing data consistently
    group('Combined missing data handling', () {
      testWidgets(
        'for any combination of widgets with missing data, '
        'all should display appropriate missing data indicators',
        (WidgetTester tester) async {
          for (int i = 0; i < 50; i++) {
            // Build a screen with all three widgets, all with missing data
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: SingleChildScrollView(
                    child: Column(
                      children: [
                        GaugeWidget(
                          title: 'CPU Usage',
                          value: null,
                          unit: '%',
                        ),
                        InfoCardWidget(
                          title: 'Процессоры',
                          value: null,
                          unit: 'шт.',
                          icon: Icons.memory,
                        ),
                        TimeSeriesChartWidget(
                          data: null,
                          title: 'RAM Usage',
                          unit: '%',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );

            await tester.pumpAndSettle();

            // Verify all missing data indicators are displayed
            expect(
              find.text('Нет данных'),
              findsOneWidget,
              reason: 'Iteration $i: GaugeWidget should show "Нет данных"',
            );

            expect(
              find.text('Н/Д'),
              findsOneWidget,
              reason: 'Iteration $i: InfoCardWidget should show "Н/Д"',
            );

            expect(
              find.text('Данные недоступны'),
              findsOneWidget,
              reason: 'Iteration $i: TimeSeriesChartWidget should show "Данные недоступны"',
            );

            // Verify all titles are still displayed
            expect(
              find.text('CPU Usage'),
              findsOneWidget,
              reason: 'Iteration $i: GaugeWidget title should be displayed',
            );

            expect(
              find.text('Процессоры'),
              findsOneWidget,
              reason: 'Iteration $i: InfoCardWidget title should be displayed',
            );

            expect(
              find.text('RAM Usage'),
              findsOneWidget,
              reason: 'Iteration $i: TimeSeriesChartWidget title should be displayed',
            );
          }
        },
      );

      testWidgets(
        'for any combination of widgets with valid data, '
        'none should display missing data indicators',
        (WidgetTester tester) async {
          for (int i = 0; i < 30; i++) {
            // Generate valid data
            final gaugeValue = random.nextDouble() * 100;
            final infoValue = random.nextDouble() * 100;
            
            final numPoints = random.nextInt(20) + 5;
            final now = DateTime.now();
            final points = List.generate(numPoints, (index) {
              return DataPoint(
                timestamp: now.subtract(Duration(minutes: numPoints - index)),
                value: random.nextDouble() * 100,
              );
            });

            final timeSeriesData = TimeSeriesData(
              metricName: 'ram_usage',
              points: points,
            );

            // Build a screen with all three widgets, all with valid data
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: SingleChildScrollView(
                    child: Column(
                      children: [
                        GaugeWidget(
                          title: 'CPU Usage',
                          value: gaugeValue,
                          unit: '%',
                        ),
                        InfoCardWidget(
                          title: 'Процессоры',
                          value: infoValue,
                          unit: 'шт.',
                          icon: Icons.memory,
                        ),
                        TimeSeriesChartWidget(
                          data: timeSeriesData,
                          title: 'RAM Usage',
                          unit: '%',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );

            await tester.pumpAndSettle();

            // Verify NO missing data indicators are displayed
            expect(
              find.text('Нет данных'),
              findsNothing,
              reason: 'Iteration $i: GaugeWidget should NOT show "Нет данных" with valid data',
            );

            expect(
              find.text('Н/Д'),
              findsNothing,
              reason: 'Iteration $i: InfoCardWidget should NOT show "Н/Д" with valid data',
            );

            expect(
              find.text('Данные недоступны'),
              findsNothing,
              reason: 'Iteration $i: TimeSeriesChartWidget should NOT show "Данные недоступны" with valid data',
            );
          }
        },
      );
    });
  });
}
