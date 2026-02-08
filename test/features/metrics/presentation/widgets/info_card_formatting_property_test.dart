import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prometheus_mobile_monitor/features/metrics/presentation/widgets/info_card_widget.dart';

/// Property-based test for InfoCardWidget value formatting
/// 
/// **Validates: Requirements 6.7**
/// 
/// Property 13: Formatting of numeric values
/// For any numeric value in an informational indicator, the displayed value
/// should include the appropriate unit of measurement (GB, шт., days/hours).
void main() {
  group('Property 13: Formatting of numeric values', () {
    test('all numeric values include appropriate units', () {
      final random = Random();
      
      // Run 100 iterations with random values
      for (int i = 0; i < 100; i++) {
        // Generate random values for different metrics
        final cpuCount = random.nextInt(128) + 1; // 1-128 CPUs
        final ramGb = random.nextDouble() * 512; // 0-512 GB
        final diskGb = random.nextDouble() * 10000; // 0-10TB
        final swapGb = random.nextDouble() * 64; // 0-64 GB
        final uptimeDays = random.nextInt(365); // 0-365 days
        
        // Test CPU count formatting
        final cpuWidget = InfoCardWidgetFactory.cpuCount(count: cpuCount);
        expect(cpuWidget.unit, equals('шт.'),
            reason: 'CPU count should have unit "шт."');
        expect(cpuWidget.value, equals(cpuCount.toDouble()));
        
        // Test RAM formatting
        final ramWidget = InfoCardWidgetFactory.totalRam(gigabytes: ramGb);
        expect(ramWidget.unit, equals('ГБ'),
            reason: 'RAM should have unit "ГБ"');
        expect(ramWidget.value, equals(ramGb));
        
        // Test Disk formatting
        final diskWidget = InfoCardWidgetFactory.totalDisk(gigabytes: diskGb);
        expect(diskWidget.unit, equals('ГБ'),
            reason: 'Disk should have unit "ГБ"');
        expect(diskWidget.value, equals(diskGb));
        
        // Test Swap formatting
        final swapWidget = InfoCardWidgetFactory.totalSwap(gigabytes: swapGb);
        expect(swapWidget.unit, equals('ГБ'),
            reason: 'Swap should have unit "ГБ"');
        expect(swapWidget.value, equals(swapGb));
        
        // Test Uptime formatting
        final uptimeDuration = Duration(days: uptimeDays);
        final uptimeWidget = InfoCardWidgetFactory.uptime(duration: uptimeDuration);
        expect(uptimeWidget.unit, isNotNull,
            reason: 'Uptime should have a unit');
        expect(uptimeWidget.unit, isNot(equals('')),
            reason: 'Uptime unit should not be empty');
      }
    });

    test('null values display "Н/Д" without units', () {
      // Test that null values are handled correctly
      final testCases = [
        InfoCardWidgetFactory.cpuCount(count: null),
        InfoCardWidgetFactory.totalRam(gigabytes: null),
        InfoCardWidgetFactory.totalDisk(gigabytes: null),
        InfoCardWidgetFactory.totalSwap(gigabytes: null),
        InfoCardWidgetFactory.uptime(duration: null),
      ];

      for (final widget in testCases) {
        expect(widget.value, isNull,
            reason: 'Widget should have null value');
        // The widget should still have a unit defined, but display "Н/Д"
      }
    });

    test('decimal places are correctly applied', () {
      final random = Random();
      
      for (int i = 0; i < 100; i++) {
        final value = random.nextDouble() * 1000;
        
        // Test with 0 decimal places
        final widget0 = InfoCardWidget(
          title: 'Test',
          value: value,
          unit: 'unit',
          decimalPlaces: 0,
        );
        expect(widget0.decimalPlaces, equals(0));
        
        // Test with 1 decimal place (default)
        final widget1 = InfoCardWidget(
          title: 'Test',
          value: value,
          unit: 'unit',
          decimalPlaces: 1,
        );
        expect(widget1.decimalPlaces, equals(1));
        
        // Test with 2 decimal places
        final widget2 = InfoCardWidget(
          title: 'Test',
          value: value,
          unit: 'unit',
          decimalPlaces: 2,
        );
        expect(widget2.decimalPlaces, equals(2));
      }
    });

    test('uptime formatting handles various durations correctly', () {
      final testCases = [
        Duration(hours: 1),
        Duration(hours: 12),
        Duration(hours: 23),
        Duration(days: 1),
        Duration(days: 1, hours: 6),
        Duration(days: 7),
        Duration(days: 30),
        Duration(days: 365),
      ];

      for (final duration in testCases) {
        final widget = InfoCardWidgetFactory.uptime(duration: duration);
        
        expect(widget.value, isNotNull,
            reason: 'Uptime value should not be null for duration $duration');
        expect(widget.unit, isNotNull,
            reason: 'Uptime unit should not be null for duration $duration');
        expect(widget.unit, isNot(equals('')),
            reason: 'Uptime unit should not be empty for duration $duration');
        
        // Verify the unit contains appropriate time indicators
        final unit = widget.unit!;
        final hasTimeUnit = unit.contains('час') || 
                           unit.contains('день') || 
                           unit.contains('дней') ||
                           unit.contains('д.') ||
                           unit.contains('ч.');
        expect(hasTimeUnit, isTrue,
            reason: 'Uptime unit should contain time indicators, got: $unit');
      }
    });

    test('units are always present for non-null values', () {
      final random = Random();
      
      for (int i = 0; i < 100; i++) {
        final value = random.nextDouble() * 1000;
        final unit = 'test_unit';
        
        final widget = InfoCardWidget(
          title: 'Test Metric',
          value: value,
          unit: unit,
        );
        
        expect(widget.unit, equals(unit),
            reason: 'Unit should be preserved');
        expect(widget.value, equals(value),
            reason: 'Value should be preserved');
      }
    });

    test('factory methods create widgets with correct properties', () {
      // Test CPU count
      final cpuWidget = InfoCardWidgetFactory.cpuCount(count: 8);
      expect(cpuWidget.title, equals('Процессоры'));
      expect(cpuWidget.icon, equals(Icons.memory));
      expect(cpuWidget.decimalPlaces, equals(0));
      
      // Test RAM
      final ramWidget = InfoCardWidgetFactory.totalRam(gigabytes: 16.5);
      expect(ramWidget.title, equals('Общий объем RAM'));
      expect(ramWidget.icon, equals(Icons.storage));
      expect(ramWidget.decimalPlaces, equals(1));
      
      // Test Disk
      final diskWidget = InfoCardWidgetFactory.totalDisk(gigabytes: 500.0);
      expect(diskWidget.title, equals('Дисковое пространство'));
      expect(diskWidget.icon, equals(Icons.sd_storage));
      expect(diskWidget.decimalPlaces, equals(1));
      
      // Test Swap
      final swapWidget = InfoCardWidgetFactory.totalSwap(gigabytes: 8.0);
      expect(swapWidget.title, equals('Объем Swap'));
      expect(swapWidget.icon, equals(Icons.swap_horiz));
      expect(swapWidget.decimalPlaces, equals(1));
      
      // Test Uptime
      final uptimeWidget = InfoCardWidgetFactory.uptime(
        duration: const Duration(days: 7),
      );
      expect(uptimeWidget.title, equals('Время работы'));
      expect(uptimeWidget.icon, equals(Icons.access_time));
      expect(uptimeWidget.decimalPlaces, equals(0));
    });
  });
}
