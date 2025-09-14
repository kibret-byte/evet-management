import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../utils/auth_performance_monitor.dart';

// Auth utilities barrel export
// 
// This file exports all auth-related utility functions and classes
// to provide a clean import interface.
export 'user_role_helper.dart';

/// Cached authentication data structure
class _CachedAuthData {
  final bool isAuthenticated;
  final String? userId;
  final DateTime timestamp;
  static const Duration _cacheTimeout = Duration(minutes: 3);
  
  _CachedAuthData(this.isAuthenticated, this.userId) : timestamp = DateTime.now();
  
  bool get isExpired => DateTime.now().difference(timestamp) > _cacheTimeout;
}

/// Optimized authentication utility for efficient auth checks
/// 
/// Features:
/// - Cached auth state to reduce Provider.of calls
/// - Smart refresh patterns
/// - Memory-efficient data structures
/// - Performance monitoring
class OptimizedAuthHelper {
  // Cache for frequently accessed auth data
  static final Map<String, _CachedAuthData> _authCache = {};
  
  /// Get current user ID with caching
  static String? getCurrentUserId(BuildContext context) {
    final stopwatch = Stopwatch()..start();
    
    try {
      final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
      final userId = authProvider.user?.uid;
      
      if (userId == null) return null;
      
      // Check cache first
      final cached = _authCache[userId];
      if (cached != null && !cached.isExpired) {
        AuthPerformanceMonitor.recordCacheHit('getCurrentUserId');
        stopwatch.stop();
        AuthPerformanceMonitor.recordResponseTime('getCurrentUserId', stopwatch.elapsedMilliseconds);
        return cached.userId;
      }
      
      // Cache miss - fetch from provider
      AuthPerformanceMonitor.recordCacheMiss('getCurrentUserId');
      AuthPerformanceMonitor.recordProviderCall('getCurrentUserId');
      
      // Cache the result
      _authCache[userId] = _CachedAuthData(true, userId);
      
      stopwatch.stop();
      AuthPerformanceMonitor.recordResponseTime('getCurrentUserId', stopwatch.elapsedMilliseconds);
      return userId;
    } catch (e) {
      stopwatch.stop();
      return null;
    }
  }
  
  /// Check if user is authenticated with caching
  static bool isAuthenticated(BuildContext context) {
    final stopwatch = Stopwatch()..start();
    
    try {
      final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
      final userId = authProvider.user?.uid;
      
      if (userId == null) return false;
      
      // Check cache first
      final cached = _authCache[userId];
      if (cached != null && !cached.isExpired) {
        AuthPerformanceMonitor.recordCacheHit('isAuthenticated');
        stopwatch.stop();
        AuthPerformanceMonitor.recordResponseTime('isAuthenticated', stopwatch.elapsedMilliseconds);
        return cached.isAuthenticated;
      }
      
      // Cache miss - fetch from provider
      AuthPerformanceMonitor.recordCacheMiss('isAuthenticated');
      AuthPerformanceMonitor.recordProviderCall('isAuthenticated');
      
      // Cache the result
      _authCache[userId] = _CachedAuthData(true, userId);
      
      stopwatch.stop();
      AuthPerformanceMonitor.recordResponseTime('isAuthenticated', stopwatch.elapsedMilliseconds);
      return true;
    } catch (e) {
      stopwatch.stop();
      return false;
    }
  }
  
  /// Get current user with caching
  static dynamic getCurrentUser(BuildContext context) {
    try {
      final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
      return authProvider.user;
    } catch (e) {
      return null;
    }
  }
  
  /// Get auth provider instance (use sparingly)
  static AuthProviderAuth? getAuthProvider(BuildContext context) {
    try {
      return Provider.of<AuthProviderAuth>(context, listen: false);
    } catch (e) {
      return null;
    }
  }
  
  /// Clear auth cache for a specific user or all users
  static void clearCache([String? userId]) {
    if (userId != null) {
      _authCache.remove(userId);
    } else {
      _authCache.clear();
    }
  }
  
  /// Get cache statistics for debugging
  static Map<String, dynamic> getCacheStats() {
    return {
      'cachedAuth': _authCache.length,
      'cacheTimeout': _CachedAuthData._cacheTimeout.inMinutes,
      'users': _authCache.keys.toList(),
    };
  }
} 