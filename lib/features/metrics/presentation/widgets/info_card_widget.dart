import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// A widget that displays an informational metric indicator.
/// 
/// Shows static information about server characteristics like CPU count,
/// total RAM, disk space, uptime, etc. with proper formatting and units.
/// 
/// Validates: Requirements 6.1-6.7
class InfoCardWidget extends StatelessWidget {
  /// The title/label of the information being displayed
  final String title;
  
  /// The value to display. If null, shows "Н/Д" (Not Available)
  final double? value;
  
  /// The unit of measurement (e.g., "GB", "шт.", "дней")
  final String? unit;
  
  /// Optional icon to display
  final IconData? icon;
  
  /// Number of decimal places to show (default: 1)
  final int decimalPlaces;

  const InfoCardWidget({
    super.key,
    required this.title,
    required this.value,
    this.unit,
    this.icon,
    this.decimalPlaces = 1,
  });

  /// Formats the value with appropriate decimal places and units
  /// Validates: Requirements 6.7
  String _formatValue() {
    if (value == null) {
      return 'Н/Д'; // Not Available
    }
    
    final formatter = NumberFormat.decimalPattern('ru');
    final formattedNumber = value!.toStringAsFixed(decimalPlaces);
    
    if (unit != null && unit!.isNotEmpty) {
      return '$formattedNumber $unit';
    }
    
    return formattedNumber;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDataAvailable = value != null;
    
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon and Title Row
            Row(
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 24,
                    color: isDataAvailable
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface.withOpacity(0.5),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // Value
            Text(
              _formatValue(),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: isDataAvailable
                    ? theme.colorScheme.onSurface
                    : theme.colorScheme.onSurface.withOpacity(0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Extension to create common InfoCardWidget instances
extension InfoCardWidgetFactory on InfoCardWidget {
  /// Creates an InfoCardWidget for CPU count
  /// Validates: Requirements 6.1
  static InfoCardWidget cpuCount({required int? count}) {
    return InfoCardWidget(
      title: 'Процессоры',
      value: count?.toDouble(),
      unit: 'шт.',
      icon: Icons.memory,
      decimalPlaces: 0,
    );
  }

  /// Creates an InfoCardWidget for total RAM
  /// Validates: Requirements 6.2
  static InfoCardWidget totalRam({required double? gigabytes}) {
    return InfoCardWidget(
      title: 'Общий объем RAM',
      value: gigabytes,
      unit: 'ГБ',
      icon: Icons.storage,
      decimalPlaces: 1,
    );
  }

  /// Creates an InfoCardWidget for total disk space
  /// Validates: Requirements 6.3
  static InfoCardWidget totalDisk({required double? gigabytes}) {
    return InfoCardWidget(
      title: 'Дисковое пространство',
      value: gigabytes,
      unit: 'ГБ',
      icon: Icons.sd_storage,
      decimalPlaces: 1,
    );
  }

  /// Creates an InfoCardWidget for system uptime
  /// Validates: Requirements 6.4
  static InfoCardWidget uptime({required Duration? duration}) {
    double? value;
    String? unit;
    
    if (duration != null) {
      final days = duration.inDays;
      final hours = duration.inHours % 24;
      
      if (days > 0) {
        value = days.toDouble();
        unit = days == 1 ? 'день' : 'дней';
        
        // Add hours if less than 7 days
        if (days < 7 && hours > 0) {
          unit = '$days д. $hours ч.';
          value = days.toDouble(); // Keep value as days for display
        }
      } else {
        value = hours.toDouble();
        unit = hours == 1 ? 'час' : 'часов';
      }
    }
    
    return InfoCardWidget(
      title: 'Время работы',
      value: value,
      unit: unit,
      icon: Icons.access_time,
      decimalPlaces: 0,
    );
  }

  /// Creates an InfoCardWidget for total Swap
  /// Validates: Requirements 6.5
  static InfoCardWidget totalSwap({required double? gigabytes}) {
    return InfoCardWidget(
      title: 'Объем Swap',
      value: gigabytes,
      unit: 'ГБ',
      icon: Icons.swap_horiz,
      decimalPlaces: 1,
    );
  }
}
