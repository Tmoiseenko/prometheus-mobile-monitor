import 'package:flutter/material.dart';

/// Enum representing available time periods for metrics display
enum TimePeriod {
  oneHour('1h', Duration(hours: 1)),
  sixHours('6h', Duration(hours: 6)),
  twentyFourHours('24h', Duration(hours: 24)),
  sevenDays('7d', Duration(days: 7));

  final String label;
  final Duration duration;

  const TimePeriod(this.label, this.duration);
}

/// Widget for selecting time period for metrics display
/// 
/// Displays a row of buttons for different time periods (1h, 6h, 24h, 7d).
/// The selected period is visually highlighted.
/// 
/// Example usage:
/// ```dart
/// PeriodSelectorWidget(
///   selectedPeriod: TimePeriod.oneHour,
///   onPeriodChanged: (period) {
///     // Handle period change
///   },
/// )
/// ```
class PeriodSelectorWidget extends StatelessWidget {
  final TimePeriod selectedPeriod;
  final ValueChanged<TimePeriod> onPeriodChanged;

  const PeriodSelectorWidget({
    Key? key,
    required this.selectedPeriod,
    required this.onPeriodChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: TimePeriod.values.map((period) {
          final isSelected = period == selectedPeriod;
          
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: Material(
                color: isSelected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(8.0),
                elevation: isSelected ? 2.0 : 0.0,
                child: InkWell(
                  onTap: () => onPeriodChanged(period),
                  borderRadius: BorderRadius.circular(8.0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 12.0,
                      horizontal: 8.0,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: isSelected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outline.withOpacity(0.5),
                        width: isSelected ? 2.0 : 1.0,
                      ),
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                    child: Center(
                      child: Text(
                        period.label,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: isSelected
                              ? theme.colorScheme.onPrimary
                              : theme.colorScheme.onSurface,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
