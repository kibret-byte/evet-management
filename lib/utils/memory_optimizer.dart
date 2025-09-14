import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class MemoryOptimizer {
  static final MemoryOptimizer _instance = MemoryOptimizer._internal();
  factory MemoryOptimizer() => _instance;
  MemoryOptimizer._internal();

  final Map<String, DateTime> _cacheTimestamps = {};
  final Map<String, dynamic> _cache = {};
  static const Duration _defaultCacheTimeout = Duration(minutes: 5);

  /// Initialize the memory optimizer
  void initialize() {
    if (kDebugMode) {
      debugPrint('🚀 Memory Optimizer initialized');
    }
    
    // Set up periodic cache cleanup
    _setupPeriodicCleanup();
  }

  /// Set up periodic cache cleanup
  void _setupPeriodicCleanup() {
    // Clean up expired cache entries every 2 minutes
    Timer.periodic(const Duration(minutes: 2), (timer) {
      cleanupExpiredCache();
    });
  }

  /// Cache an object with optional timeout
  void cacheObject(String key, dynamic object, {Duration? timeout}) {
    if (kDebugMode) {
      debugPrint('💾 Caching object: $key');
    }
    _cache[key] = object;
    _cacheTimestamps[key] = DateTime.now();
    
    // Set up automatic cleanup
    final cacheTimeout = timeout ?? _defaultCacheTimeout;
    Future.delayed(cacheTimeout, () {
      if (_cacheTimestamps[key] != null) {
        final age = DateTime.now().difference(_cacheTimestamps[key]!);
        if (age >= cacheTimeout) {
          removeFromCache(key);
        }
      }
    });
  }

  /// Get cached object
  T? getCachedObject<T>(String key) {
    final timestamp = _cacheTimestamps[key];
    if (timestamp != null) {
      final age = DateTime.now().difference(timestamp);
      if (age < _defaultCacheTimeout) {
        if (kDebugMode) {
          debugPrint('📦 Retrieved from cache: $key');
        }
        return _cache[key] as T?;
      } else {
        removeFromCache(key);
      }
    }
    return null;
  }

  /// Remove object from cache
  void removeFromCache(String key) {
    if (kDebugMode) {
      debugPrint('🗑️ Removing from cache: $key');
    }
    _cache.remove(key);
    _cacheTimestamps.remove(key);
  }

  /// Clear all cache
  void clearCache() {
    if (kDebugMode) {
      debugPrint('🧹 Clearing all cache');
    }
    _cache.clear();
    _cacheTimestamps.clear();
  }

  /// Clear cache by pattern
  void clearCacheByPattern(String pattern) {
    if (kDebugMode) {
      debugPrint('🗑️ Clearing cache by pattern: $pattern');
    }
    
    final keysToRemove = <String>[];
    for (final key in _cache.keys) {
      if (key.contains(pattern)) {
        keysToRemove.add(key);
      }
    }
    
    for (final key in keysToRemove) {
      _cache.remove(key);
      _cacheTimestamps.remove(key);
    }
    
    if (kDebugMode) {
      debugPrint('🗑️ Removed ${keysToRemove.length} cached items');
    }
  }

  /// Get cache statistics
  Map<String, dynamic> getCacheStats() {
    return {
      'totalItems': _cache.length,
      'totalSize': _cache.length * 1024, // Rough estimate
      'oldestItem': _cacheTimestamps.values.isNotEmpty 
          ? _cacheTimestamps.values.reduce((a, b) => a.isBefore(b) ? a : b).toIso8601String()
          : null,
      'newestItem': _cacheTimestamps.values.isNotEmpty 
          ? _cacheTimestamps.values.reduce((a, b) => a.isAfter(b) ? a : b).toIso8601String()
          : null,
    };
  }

  /// Clean up expired cache entries
  void cleanupExpiredCache() {
    final now = DateTime.now();
    final keysToRemove = <String>[];
    
    for (final entry in _cacheTimestamps.entries) {
      final age = now.difference(entry.value);
      if (age >= _defaultCacheTimeout) {
        keysToRemove.add(entry.key);
      }
    }
    
    for (final key in keysToRemove) {
      removeFromCache(key);
    }
    
    if (kDebugMode && keysToRemove.isNotEmpty) {
      debugPrint('🧹 Cleaned up ${keysToRemove.length} expired cache entries');
    }
  }
}

/// Mixin for widgets that need memory optimization
mixin MemoryOptimizedWidget<T extends StatefulWidget> on State<T> {
  final List<String> _cacheKeys = [];
  
  /// Cache an object with widget lifecycle management
  void cacheWithWidget(String key, dynamic object) {
    MemoryOptimizer().cacheObject(key, object);
    _cacheKeys.add(key);
  }
  
  /// Get cached object
  T? getCached<T>(String key) {
    return MemoryOptimizer().getCachedObject<T>(key);
  }
  
  @override
  void dispose() {
    // Clean up cached objects when widget is disposed
    for (final key in _cacheKeys) {
      MemoryOptimizer().removeFromCache(key);
    }
    _cacheKeys.clear();
    super.dispose();
  }
}

/// Extension for BuildContext to access memory optimizer
extension MemoryOptimizerExtension on BuildContext {
  MemoryOptimizer get memoryOptimizer => MemoryOptimizer();
} 
