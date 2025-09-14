import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class PerformanceMonitor {
  static final PerformanceMonitor _instance = PerformanceMonitor._internal();
  factory PerformanceMonitor() => _instance;
  PerformanceMonitor._internal();

  final Map<String, DateTime> _operationStartTimes = {};
  final Map<String, List<Duration>> _operationDurations = {};

  /// Start timing an operation
  void startOperation(String operationName) {
    if (kDebugMode) {
      _operationStartTimes[operationName] = DateTime.now();
    }
  }

  /// End timing an operation and log the duration
  void endOperation(String operationName) {
    if (kDebugMode) {
      final startTime = _operationStartTimes[operationName];
      if (startTime != null) {
        final duration = DateTime.now().difference(startTime);
        _operationDurations.putIfAbsent(operationName, () => []).add(duration);
        
        debugPrint('⏱️ $operationName took: ${duration.inMilliseconds}ms');
        
        // Log warning for slow operations
        if (duration.inMilliseconds > 1000) {
          debugPrint('⚠️ SLOW OPERATION: $operationName took ${duration.inMilliseconds}ms');
        }
      }
      _operationStartTimes.remove(operationName);
    }
  }

  /// Get average duration for an operation
  Duration getAverageDuration(String operationName) {
    final durations = _operationDurations[operationName];
    if (durations == null || durations.isEmpty) return Duration.zero;
    
    final totalMs = durations.fold<int>(0, (sum, duration) => sum + duration.inMilliseconds);
    return Duration(milliseconds: totalMs ~/ durations.length);
  }

  /// Clear all performance data
  void clear() {
    _operationStartTimes.clear();
    _operationDurations.clear();
  }

  /// Get performance summary
  Map<String, String> getPerformanceSummary() {
    final summary = <String, String>{};
    
    for (final entry in _operationDurations.entries) {
      final avgDuration = getAverageDuration(entry.key);
      summary[entry.key] = '${avgDuration.inMilliseconds}ms (${entry.value.length} calls)';
    }
    
    return summary;
  }
}

/// Widget to monitor build performance
class PerformanceWidget extends StatefulWidget {
  final Widget child;
  final String widgetName;

  const PerformanceWidget({
    super.key,
    required this.child,
    required this.widgetName,
  });

  @override
  State<PerformanceWidget> createState() => _PerformanceWidgetState();
}

class _PerformanceWidgetState extends State<PerformanceWidget> {
  @override
  void initState() {
    super.initState();
    PerformanceMonitor().startOperation('${widget.widgetName}_build');
  }

  @override
  Widget build(BuildContext context) {
    PerformanceMonitor().endOperation('${widget.widgetName}_build');
    return widget.child;
  }
} 
