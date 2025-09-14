import 'package:flutter/foundation.dart';

/// Utility class for cleaning up print statements and replacing them with proper logging
class PrintCleanup {
  /// Replace print statements with debugPrint for development
  /// In production, these will be automatically removed
  static void log(String message) {
    if (kDebugMode) {
      debugPrint('🔍 [DEBUG] $message');
    }
  }

  /// Log errors with proper formatting
  static void logError(String operation, dynamic error, [StackTrace? stackTrace]) {
    if (kDebugMode) {
      debugPrint('❌ [ERROR] $operation: $error');
      if (stackTrace != null) {
        debugPrint('📚 Stack trace: $stackTrace');
      }
    }
  }

  /// Log warnings
  static void logWarning(String message) {
    if (kDebugMode) {
      debugPrint('⚠️ [WARNING] $message');
    }
  }

  /// Log success messages
  static void logSuccess(String message) {
    if (kDebugMode) {
      debugPrint('✅ [SUCCESS] $message');
    }
  }

  /// Log performance metrics
  static void logPerformance(String operation, Duration duration) {
    if (kDebugMode) {
      final milliseconds = duration.inMilliseconds;
      if (milliseconds > 100) {
        debugPrint('⏱️ [PERFORMANCE] $operation took: ${milliseconds}ms (SLOW)');
      } else {
        debugPrint('⏱️ [PERFORMANCE] $operation took: ${milliseconds}ms');
      }
    }
  }

  /// Log user actions
  static void logUserAction(String action, [Map<String, dynamic>? data]) {
    if (kDebugMode) {
      final dataString = data != null ? ' - ${data.toString()}' : '';
      debugPrint('👤 [USER] $action$dataString');
    }
  }

  /// Log API calls
  static void logApiCall(String endpoint, [Map<String, dynamic>? params]) {
    if (kDebugMode) {
      final paramsString = params != null ? ' - ${params.toString()}' : '';
      debugPrint('🌐 [API] $endpoint$paramsString');
    }
  }

  /// Log database operations
  static void logDatabase(String operation, String collection, [String? documentId]) {
    if (kDebugMode) {
      final docString = documentId != null ? ' - Document: $documentId' : '';
      debugPrint('🗄️ [DB] $operation on $collection$docString');
    }
  }

  /// Log authentication events
  static void logAuth(String event, [String? userId]) {
    if (kDebugMode) {
      final userString = userId != null ? ' - User: $userId' : '';
      debugPrint('🔐 [AUTH] $event$userString');
    }
  }

  /// Log subscription events
  static void logSubscription(String event, [String? userId, String? plan]) {
    if (kDebugMode) {
      final details = <String>[];
      if (userId != null) details.add('User: $userId');
      if (plan != null) details.add('Plan: $plan');
      final detailsString = details.isNotEmpty ? ' - ${details.join(', ')}' : '';
      debugPrint('💳 [SUBSCRIPTION] $event$detailsString');
    }
  }

  /// Log navigation events
  static void logNavigation(String from, String to, [Map<String, dynamic>? arguments]) {
    if (kDebugMode) {
      final argsString = arguments != null ? ' - Args: ${arguments.toString()}' : '';
      debugPrint('🧭 [NAVIGATION] $from → $to$argsString');
    }
  }

  /// Log feature access
  static void logFeatureAccess(String feature, bool hasAccess, [String? userId]) {
    if (kDebugMode) {
      final userString = userId != null ? ' - User: $userId' : '';
      final status = hasAccess ? '✅ GRANTED' : '❌ DENIED';
      debugPrint('🔓 [FEATURE] $feature: $status$userString');
    }
  }

  /// Log memory operations
  static void logMemory(String operation, [String? key, int? count]) {
    if (kDebugMode) {
      final details = <String>[];
      if (key != null) details.add('Key: $key');
      if (count != null) details.add('Count: $count');
      final detailsString = details.isNotEmpty ? ' - ${details.join(', ')}' : '';
      debugPrint('💾 [MEMORY] $operation$detailsString');
    }
  }

  /// Log cache operations
  static void logCache(String operation, String key, [dynamic value]) {
    if (kDebugMode) {
      final valueString = value != null ? ' - Value: ${value.toString()}' : '';
      debugPrint('📦 [CACHE] $operation: $key$valueString');
    }
  }

  /// Log event operations
  static void logEvent(String operation, [String? eventId, String? title]) {
    if (kDebugMode) {
      final details = <String>[];
      if (eventId != null) details.add('ID: $eventId');
      if (title != null) details.add('Title: $title');
      final detailsString = details.isNotEmpty ? ' - ${details.join(', ')}' : '';
      debugPrint('🎉 [EVENT] $operation$detailsString');
    }
  }

  /// Log chat operations
  static void logChat(String operation, [String? chatId, String? message]) {
    if (kDebugMode) {
      final details = <String>[];
      if (chatId != null) details.add('Chat: $chatId');
      if (message != null) details.add('Message: ${message.length} chars');
      final detailsString = details.isNotEmpty ? ' - ${details.join(', ')}' : '';
      debugPrint('💬 [CHAT] $operation$detailsString');
    }
  }

  /// Log profile operations
  static void logProfile(String operation, [String? userId, String? field]) {
    if (kDebugMode) {
      final details = <String>[];
      if (userId != null) details.add('User: $userId');
      if (field != null) details.add('Field: $field');
      final detailsString = details.isNotEmpty ? ' - ${details.join(', ')}' : '';
      debugPrint('👤 [PROFILE] $operation$detailsString');
    }
  }

  /// Log admin operations
  static void logAdmin(String operation, [String? adminId, String? target]) {
    if (kDebugMode) {
      final details = <String>[];
      if (adminId != null) details.add('Admin: $adminId');
      if (target != null) details.add('Target: $target');
      final detailsString = details.isNotEmpty ? ' - ${details.join(', ')}' : '';
      debugPrint('👑 [ADMIN] $operation$detailsString');
    }
  }

  /// Log verification operations
  static void logVerification(String operation, [String? userId, String? status]) {
    if (kDebugMode) {
      final details = <String>[];
      if (userId != null) details.add('User: $userId');
      if (status != null) details.add('Status: $status');
      final detailsString = details.isNotEmpty ? ' - ${details.join(', ')}' : '';
      debugPrint('✅ [VERIFICATION] $operation$detailsString');
    }
  }

  /// Log payment operations
  static void logPayment(String operation, [String? userId, String? amount]) {
    if (kDebugMode) {
      final details = <String>[];
      if (userId != null) details.add('User: $userId');
      if (amount != null) details.add('Amount: $amount');
      final detailsString = details.isNotEmpty ? ' - ${details.join(', ')}' : '';
      debugPrint('💰 [PAYMENT] $operation$detailsString');
    }
  }

  /// Log notification operations
  static void logNotification(String operation, [String? userId, String? type]) {
    if (kDebugMode) {
      final details = <String>[];
      if (userId != null) details.add('User: $userId');
      if (type != null) details.add('Type: $type');
      final detailsString = details.isNotEmpty ? ' - ${details.join(', ')}' : '';
      debugPrint('🔔 [NOTIFICATION] $operation$detailsString');
    }
  }

  /// Log analytics events
  static void logAnalytics(String event, [Map<String, dynamic>? properties]) {
    if (kDebugMode) {
      final propsString = properties != null ? ' - ${properties.toString()}' : '';
      debugPrint('📊 [ANALYTICS] $event$propsString');
    }
  }

  /// Log security events
  static void logSecurity(String event, [String? userId, String? ip]) {
    if (kDebugMode) {
      final details = <String>[];
      if (userId != null) details.add('User: $userId');
      if (ip != null) details.add('IP: $ip');
      final detailsString = details.isNotEmpty ? ' - ${details.join(', ')}' : '';
      debugPrint('🔒 [SECURITY] $event$detailsString');
    }
  }

  /// Log system events
  static void logSystem(String event, [String? component, Map<String, dynamic>? data]) {
    if (kDebugMode) {
      final details = <String>[];
      if (component != null) details.add('Component: $component');
      if (data != null) details.add('Data: ${data.toString()}');
      final detailsString = details.isNotEmpty ? ' - ${details.join(', ')}' : '';
      debugPrint('⚙️ [SYSTEM] $event$detailsString');
    }
  }
} 
