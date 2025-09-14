import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../utils/performance_monitor.dart';
import '../../utils/app_disposal_manager.dart';

class AdminPerformanceMonitorWidget extends StatefulWidget {
  const AdminPerformanceMonitorWidget({super.key});

  @override
  State<AdminPerformanceMonitorWidget> createState() => _AdminPerformanceMonitorWidgetState();
}

class _AdminPerformanceMonitorWidgetState extends State<AdminPerformanceMonitorWidget> with AppDisposableMixin {
  final PerformanceMonitor _performanceMonitor = PerformanceMonitor();
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    // Refresh performance data every 5 seconds
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (mounted) {
        setState(() {});
      }
    });
    
    // Register timer for automatic disposal
    registerTimer(_refreshTimer!);
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) {
      return const SizedBox.shrink(); // Hide in release mode
    }

    final performanceSummary = _performanceMonitor.getPerformanceSummary();
    
    if (performanceSummary.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.speed, color: Colors.orange, size: 20),
                    const SizedBox(width: 8),
                    const Text(
                      'Performance Monitor',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.refresh, color: Colors.orange, size: 18),
                  onPressed: () => setState(() {}),
                  tooltip: 'Refresh metrics',
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...performanceSummary.entries.map((entry) {
              final duration = _parseDuration(entry.value);
              final isSlow = duration.inMilliseconds > 500;
              
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 2.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        entry.key,
                        style: TextStyle(
                          fontSize: 12,
                          color: isSlow ? Colors.red : Colors.grey[600],
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: isSlow ? Colors.red.withOpacity(0.1) : Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        entry.value,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isSlow ? Colors.red : Colors.green,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed: () => _performanceMonitor.clear(),
                  icon: const Icon(Icons.clear, size: 16),
                  label: const Text('Clear', style: TextStyle(fontSize: 12)),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.grey[600],
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                ),
                Text(
                  'Last updated: ${DateTime.now().toString().substring(11, 19)}',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Duration _parseDuration(String durationString) {
    try {
      final match = RegExp(r'(\d+)ms').firstMatch(durationString);
      if (match != null) {
        return Duration(milliseconds: int.parse(match.group(1)!));
      }
    } catch (e) {
      debugPrint('Error parsing duration: $e');
    }
    return Duration.zero;
  }
} 
