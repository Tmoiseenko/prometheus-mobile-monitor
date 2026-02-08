# Metric Display Widgets

This directory contains reusable widgets for displaying Prometheus metrics in the mobile application.

## Widgets

### GaugeWidget

Displays a metric value as a circular gauge with color indication.

**Features:**
- Color-coded display (green < 70%, yellow 70-90%, red > 90%)
- Animated value changes
- Handles missing data gracefully
- Customizable units

**Usage:**
```dart
GaugeWidget(
  title: 'CPU Usage',
  value: 75.5,
  unit: '%',
  enableAnimation: true,
)
```

**Validates:** Requirements 5.1-5.7

---

### InfoCardWidget

Displays static information about server characteristics.

**Features:**
- Formatted values with units
- Handles missing data (shows "Н/Д")
- Optional icon display
- Configurable decimal places

**Usage:**
```dart
// Using factory methods
InfoCardWidgetFactory.cpuCount(count: 8)
InfoCardWidgetFactory.totalRam(gigabytes: 16.5)
InfoCardWidgetFactory.totalDisk(gigabytes: 500.0)
InfoCardWidgetFactory.uptime(duration: Duration(days: 7))
InfoCardWidgetFactory.totalSwap(gigabytes: 8.0)

// Or create custom
InfoCardWidget(
  title: 'Custom Metric',
  value: 42.5,
  unit: 'units',
  icon: Icons.info,
  decimalPlaces: 2,
)
```

**Validates:** Requirements 6.1-6.7

---

### TimeSeriesChartWidget

Displays time series data as an interactive line chart.

**Features:**
- Interactive touch to show exact values
- Zoom and pan support
- Handles missing data
- Customizable line color
- Formatted time and value axes

**Usage:**
```dart
TimeSeriesChartWidget(
  data: TimeSeriesData(
    metricName: 'cpu_usage',
    points: [
      DataPoint(timestamp: DateTime.now(), value: 50.0),
      DataPoint(timestamp: DateTime.now().add(Duration(minutes: 5)), value: 55.0),
      // ... more points
    ],
  ),
  title: 'CPU Usage Over Time',
  unit: '%',
  enableInteraction: true,
  lineColor: Colors.blue,
)
```

**Validates:** Requirements 7.1, 7.4, 7.6, 7.7

---

## Testing

All widgets have comprehensive test coverage:

- **Property-based tests**: Verify universal properties across all inputs
- **Widget tests**: Test specific UI behaviors and edge cases
- **Unit tests**: Test individual components and logic

Run tests:
```bash
flutter test test/features/metrics/presentation/widgets/
```

---

## Design Guidelines

All widgets follow Material Design guidelines and:
- Support both light and dark themes
- Use consistent spacing and typography
- Handle loading and error states
- Are fully responsive
- Support accessibility features
