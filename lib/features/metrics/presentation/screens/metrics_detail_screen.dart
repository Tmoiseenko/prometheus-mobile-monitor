import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prometheus_mobile_monitor/features/metrics/domain/entities/time_series_data.dart';
import 'package:prometheus_mobile_monitor/features/metrics/domain/repositories/i_metrics_repository.dart';
import 'package:prometheus_mobile_monitor/features/metrics/presentation/providers/metrics_provider.dart';
import 'package:prometheus_mobile_monitor/features/metrics/presentation/widgets/period_selector_widget.dart';
import 'package:prometheus_mobile_monitor/features/metrics/presentation/widgets/time_series_chart_widget.dart';

/// Screen for displaying detailed time series metrics
/// 
/// Shows a time series chart for a specific metric with period selection.
/// Validates: Requirements 7.1, 7.2, 7.3, 7.4, 7.7, 10.1, 10.3
class MetricsDetailScreen extends ConsumerStatefulWidget {
  final String serverUrl;
  final String instance;
  final String metricName;
  final String metricTitle;
  final String unit;
  final Color? lineColor;

  const MetricsDetailScreen({
    Key? key,
    required this.serverUrl,
    required this.instance,
    required this.metricName,
    required this.metricTitle,
    this.unit = '%',
    this.lineColor,
  }) : super(key: key);

  @override
  ConsumerState<MetricsDetailScreen> createState() =>
      _MetricsDetailScreenState();
}

class _MetricsDetailScreenState extends ConsumerState<MetricsDetailScreen> {
  TimePeriod _selectedPeriod = TimePeriod.oneHour;
  TimeSeriesData? _timeSeriesData;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadTimeSeriesData();
  }

  /// Load time series data for the selected period
  /// Validates: Requirements 7.3, 10.1
  Future<void> _loadTimeSeriesData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final metricsRepository = ref.read(metricsRepositoryProvider);
    final result = await metricsRepository.getTimeSeriesData(
      widget.serverUrl,
      widget.instance,
      widget.metricName,
      _selectedPeriod.duration,
    );

    if (mounted) {
      result.fold(
        (failure) {
          setState(() {
            _isLoading = false;
            _errorMessage = failure.message;
          });
        },
        (data) {
          setState(() {
            _isLoading = false;
            _timeSeriesData = data;
          });
        },
      );
    }
  }

  /// Handle period change
  /// Validates: Requirements 7.2, 7.3
  void _onPeriodChanged(TimePeriod period) {
    setState(() {
      _selectedPeriod = period;
    });
    _loadTimeSeriesData();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.metricTitle),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Period selector
          // Validates: Requirements 7.2
          PeriodSelectorWidget(
            selectedPeriod: _selectedPeriod,
            onPeriodChanged: _onPeriodChanged,
          ),
          
          const Divider(height: 1),
          
          // Content area
          Expanded(
            child: _buildContent(theme),
          ),
        ],
      ),
    );
  }

  /// Build the main content area
  /// Validates: Requirements 7.1, 7.4, 10.1, 10.3
  Widget _buildContent(ThemeData theme) {
    // Show loading indicator
    // Validates: Requirements 10.1
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              'Загрузка данных...',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
          ],
        ),
      );
    }

    // Show error message
    // Validates: Requirements 10.3
    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                'Ошибка загрузки данных',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _loadTimeSeriesData,
                icon: const Icon(Icons.refresh),
                label: const Text('Повторить попытку'),
              ),
            ],
          ),
        ),
      );
    }

    // Show time series chart
    // Validates: Requirements 7.1, 7.4
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TimeSeriesChartWidget(
            data: _timeSeriesData,
            title: widget.metricTitle,
            unit: widget.unit,
            lineColor: widget.lineColor,
          ),
          
          // Additional info
          if (_timeSeriesData != null && _timeSeriesData!.points.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 16.0),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Информация',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildInfoRow(
                        'Период',
                        _selectedPeriod.label,
                        theme,
                      ),
                      _buildInfoRow(
                        'Точек данных',
                        '${_timeSeriesData!.points.length}',
                        theme,
                      ),
                      _buildInfoRow(
                        'Среднее значение',
                        '${_calculateAverage().toStringAsFixed(1)}${widget.unit}',
                        theme,
                      ),
                      _buildInfoRow(
                        'Минимум',
                        '${_calculateMin().toStringAsFixed(1)}${widget.unit}',
                        theme,
                      ),
                      _buildInfoRow(
                        'Максимум',
                        '${_calculateMax().toStringAsFixed(1)}${widget.unit}',
                        theme,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Build an info row
  Widget _buildInfoRow(String label, String value, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  /// Calculate average value
  double _calculateAverage() {
    if (_timeSeriesData == null || _timeSeriesData!.points.isEmpty) {
      return 0.0;
    }
    
    final sum = _timeSeriesData!.points
        .map((p) => p.value)
        .reduce((a, b) => a + b);
    return sum / _timeSeriesData!.points.length;
  }

  /// Calculate minimum value
  double _calculateMin() {
    if (_timeSeriesData == null || _timeSeriesData!.points.isEmpty) {
      return 0.0;
    }
    
    return _timeSeriesData!.points
        .map((p) => p.value)
        .reduce((a, b) => a < b ? a : b);
  }

  /// Calculate maximum value
  double _calculateMax() {
    if (_timeSeriesData == null || _timeSeriesData!.points.isEmpty) {
      return 0.0;
    }
    
    return _timeSeriesData!.points
        .map((p) => p.value)
        .reduce((a, b) => a > b ? a : b);
  }
}
