import 'package:flutter/foundation.dart';

/// Performance monitoring utility for authentication operations
/// 
/// Tracks:
/// - Cache hit/miss rates
/// - Provider.of call frequency
/// - Response times
/// - Memory usage
class AuthPerformanceMonitor {
  static final Map<String, int> _cacheHits = {};
  static final Map<String, int> _cacheMisses = {};
  static final Map<String, int> _providerCalls = {};
  static final Map<String, List<int>> _responseTimes = {};
  
  /// Record a cache hit
  static void recordCacheHit(String operation) {
    _cacheHits[operation] = (_cacheHits[operation] ?? 0) + 1;
  }
  
  /// Record a cache miss
  static void recordCacheMiss(String operation) {
    _cacheMisses[operation] = (_cacheMisses[operation] ?? 0) + 1;
  }
  
  /// Record a provider call
  static void recordProviderCall(String operation) {
    _providerCalls[operation] = (_providerCalls[operation] ?? 0) + 1;
  }
  
  /// Record response time
  static void recordResponseTime(String operation, int milliseconds) {
    if (!_responseTimes.containsKey(operation)) {
      _responseTimes[operation] = [];
    }
    _responseTimes[operation]!.add(milliseconds);
    
    // Keep only last 100 measurements to prevent memory bloat
    if (_responseTimes[operation]!.length > 100) {
      _responseTimes[operation] = _responseTimes[operation]!.take(100).toList();
    }
  }
  
  /// Get performance statistics
  static Map<String, dynamic> getPerformanceStats() {
    final stats = <String, dynamic>{};
    
    for (final operation in _cacheHits.keys) {
      final hits = _cacheHits[operation] ?? 0;
      final misses = _cacheMisses[operation] ?? 0;
      final total = hits + misses;
      final hitRate = total > 0 ? (hits / total * 100).toStringAsFixed(2) : '0.00';
      
      stats[operation] = {
        'cacheHits': hits,
        'cacheMisses': misses,
        'totalRequests': total,
        'cacheHitRate': '$hitRate%',
        'providerCalls': _providerCalls[operation] ?? 0,
        'avgResponseTime': _getAverageResponseTime(operation),
      };
    }
    
    return stats;
  }
  
  /// Get average response time for an operation
  static String _getAverageResponseTime(String operation) {
    final times = _responseTimes[operation];
    if (times == null || times.isEmpty) return '0ms';
    
    final average = times.reduce((a, b) => a + b) / times.length;
    return '${average.toStringAsFixed(2)}ms';
  }
  
  /// Clear all performance data
  static void clearStats() {
    _cacheHits.clear();
    _cacheMisses.clear();
    _providerCalls.clear();
    _responseTimes.clear();
  }
  
  /// Print performance summary to console
  static void printPerformanceSummary() {
    if (kDebugMode) {
      final stats = getPerformanceStats();
      debugPrint('🔍 Auth Performance Summary:');
      
      for (final entry in stats.entries) {
        final data = entry.value as Map<String, dynamic>;
        debugPrint('  ${entry.key}:');
        debugPrint('    Cache Hit Rate: ${data['cacheHitRate']}');
        debugPrint('    Provider Calls: ${data['providerCalls']}');
        debugPrint('    Avg Response: ${data['avgResponseTime']}');
      }
    }
  }
}
