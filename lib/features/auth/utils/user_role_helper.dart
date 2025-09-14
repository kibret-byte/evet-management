import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../models/user_role.dart';
import '../../../utils/auth_performance_monitor.dart';

/// Cached user data structure
class _CachedUserData {
  final UserRole role;
  final DateTime timestamp;
  final String userId;
  static const Duration _cacheTimeout = Duration(minutes: 5);
  
  _CachedUserData(this.role, this.userId) : timestamp = DateTime.now();
  
  bool get isExpired => DateTime.now().difference(timestamp) > _cacheTimeout;
}

/// Optimized utility class for efficient user role access
/// 
/// Features:
/// - Local caching to reduce Provider.of calls
/// - Smart refresh patterns
/// - Memory-efficient data structures
/// - Performance monitoring
class UserRoleHelper {
  // Cache for frequently accessed data
  static final Map<String, _CachedUserData> _userCache = {};
  
  /// Get current user role with caching
  /// 
  /// Returns cached role if available and valid, otherwise fetches from provider.
  static UserRole? getUserRole(BuildContext context) {
    final stopwatch = Stopwatch()..start();
    
    try {
      final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
      final userId = authProvider.user?.uid;
      
      if (userId == null) return null;
      
      // Check cache first
      final cached = _userCache[userId];
      if (cached != null && !cached.isExpired) {
        AuthPerformanceMonitor.recordCacheHit('getUserRole');
        stopwatch.stop();
        AuthPerformanceMonitor.recordResponseTime('getUserRole', stopwatch.elapsedMilliseconds);
        return cached.role;
      }
      
      // Cache miss - fetch from provider
      AuthPerformanceMonitor.recordCacheMiss('getUserRole');
      AuthPerformanceMonitor.recordProviderCall('getUserRole');
      
      final role = authProvider.userRole;
      if (role != null) {
        _userCache[userId] = _CachedUserData(role, userId);
      }
      
      stopwatch.stop();
      AuthPerformanceMonitor.recordResponseTime('getUserRole', stopwatch.elapsedMilliseconds);
      return role;
    } catch (e) {
      stopwatch.stop();
      return null;
    }
  }

  /// Get current user role with default fallback (cached)
  static UserRole getUserRoleWithDefault(
    BuildContext context, {
    UserRole defaultRole = UserRole.client,
  }) {
    return getUserRole(context) ?? defaultRole;
  }

  /// Check if current user is admin (cached)
  static bool isAdmin(BuildContext context) {
    return getUserRole(context) == UserRole.admin;
  }

  /// Check if current user is service provider (cached)
  static bool isServiceProvider(BuildContext context) {
    return getUserRole(context) == UserRole.serviceProvider;
  }

  /// Check if current user is client (cached)
  static bool isClient(BuildContext context) {
    return getUserRole(context) == UserRole.client;
  }

  /// Get user role display name (cached)
  static String getUserRoleDisplayName(BuildContext context) {
    final role = getUserRole(context);
    return role?.displayName ?? 'User';
  }

  /// Check if user has any of the specified roles (cached)
  static bool hasAnyRole(BuildContext context, List<UserRole> roles) {
    final userRole = getUserRole(context);
    return userRole != null && roles.contains(userRole);
  }

  /// Check if user has all of the specified roles (cached)
  static bool hasAllRoles(BuildContext context, List<UserRole> roles) {
    final userRole = getUserRole(context);
    return userRole != null && roles.contains(userRole);
  }

  /// Get user role from AuthProvider directly (no caching)
  static UserRole? getUserRoleFromProvider(AuthProviderAuth authProvider) {
    return authProvider.userRole;
  }
  
  /// Clear cache for a specific user or all users
  static void clearCache([String? userId]) {
    if (userId != null) {
      _userCache.remove(userId);
    } else {
      _userCache.clear();
    }
  }
  
  /// Get cache statistics for debugging
  static Map<String, dynamic> getCacheStats() {
    return {
      'cachedUsers': _userCache.length,
      'cacheTimeout': _CachedUserData._cacheTimeout.inMinutes,
      'users': _userCache.keys.toList(),
    };
  }
} 