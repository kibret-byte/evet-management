import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_role.dart';
import '../models/subscription_status.dart';
import '../providers/auth_provider.dart';

/// Subscription information
class SubscriptionInfo {
  final bool isActive;
  final UserRole userRole;
  final String subscriptionType; // 'monthly', 'yearly', 'lifetime'
  final DateTime? startDate;
  final DateTime? expirationDate;
  final bool isTrial;

  SubscriptionInfo({
    required this.isActive,
    required this.userRole,
    required this.subscriptionType,
    this.startDate,
    this.expirationDate,
    this.isTrial = false,
  });

  bool get isExpired {
    if (!isActive) return true;
    if (expirationDate == null) return false;
    return DateTime.now().isAfter(expirationDate!);
  }

  bool get isMonthly => subscriptionType == 'monthly';
  bool get isYearly => subscriptionType == 'yearly';
  bool get isLifetime => subscriptionType == 'lifetime';
}

class AccessControlService {
  // Feature constants
  static const String featureChat = 'chat';
  static const String featureProfileView = 'profile_view';
  static const String featureGroupChat = 'group_chat';
  static const String featureBroadcast = 'broadcast';
  static const String featureEventCreation = 'event_creation';
  static const String featureAdvancedSearch = 'advanced_search';
  static const String featureAnalytics = 'analytics';
  static const String featureExperience = 'experience';
  static const String featureGallery = 'gallery';

  // Local subscription state - organized by user role and subscription type
  static final Map<String, SubscriptionInfo> _subscriptions = {};
  static final Map<String, DateTime> _cacheTimestamps = {};
  static const Duration _cacheTTL = Duration(minutes: 5); // Cache for 5 minutes
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Check if cached data is still valid
  static bool _isCacheValid(String userId) {
    final timestamp = _cacheTimestamps[userId];
    if (timestamp == null) return false;
    return DateTime.now().difference(timestamp) < _cacheTTL;
  }

  /// Update cache timestamp
  static void _updateCacheTimestamp(String userId) {
    _cacheTimestamps[userId] = DateTime.now();
  }

  /// Set subscription status for a specific user
  static void setSubscriptionStatus({
    required String userId,
    required bool isActive,
    required UserRole userRole,
    required String subscriptionType,
    DateTime? startDate,
    DateTime? expirationDate,
    bool isTrial = false,
  }) {
    _subscriptions[userId] = SubscriptionInfo(
      isActive: isActive,
      userRole: userRole,
      subscriptionType: subscriptionType,
      startDate: startDate ?? DateTime.now(),
      expirationDate: expirationDate,
      isTrial: isTrial,
    );
    
    debugPrint('🔧 Subscription set for user $userId: Active=$isActive, Role=$userRole, Type=$subscriptionType');
  }

  /// Get subscription info for a user from Firebase
  static Future<SubscriptionInfo?> getSubscriptionInfo(String userId) async {
    try {
      debugPrint('🔍 Looking for subscription data for user: $userId');
      
      // First check local cache with TTL
      if (_subscriptions.containsKey(userId) && _isCacheValid(userId)) {
        final localInfo = _subscriptions[userId]!;
        if (localInfo.isActive && !localInfo.isExpired) {
          debugPrint('✅ Using cached subscription data for user $userId');
          return localInfo;
        }
      }

      // Try both collections in parallel for faster response
      final futures = <Future<SubscriptionInfo?>>[];
      
      // Query subscription_status collection
      futures.add(_querySubscriptionStatus(userId));
      
      // Query subscriptions collection as fallback
      futures.add(_querySubscriptions(userId));
      
      // Wait for the first successful result
      for (final future in futures) {
        try {
          final result = await future;
          if (result != null) {
            _updateCacheTimestamp(userId);
            return result;
          }
        } catch (e) {
          debugPrint('⚠️ Query failed: $e');
        }
      }

      debugPrint('❌ No subscription data found for user $userId');
      return null;
    } catch (e) {
      debugPrint('❌ Error getting subscription info: $e');
      return null;
    }
  }

  /// Query subscription_status collection
  static Future<SubscriptionInfo?> _querySubscriptionStatus(String userId) async {
    try {
      debugPrint('🔍 Checking subscription_status collection...');
      final subscriptionQuery = await _firestore
          .collection('subscription_status')
          .where('userId', isEqualTo: userId)
          .limit(1) // Limit to 1 for faster response
          .get();

      debugPrint('📊 Found ${subscriptionQuery.docs.length} documents in subscription_status');

      if (subscriptionQuery.docs.isNotEmpty) {
        final doc = subscriptionQuery.docs.first;
        final subscriptionData = doc.data();
        
        debugPrint('📄 Subscription data: $subscriptionData');
        
        return _parseSubscriptionData(subscriptionData, 'subscription_status');
      }
    } catch (e) {
      debugPrint('⚠️ Error querying subscription_status collection: $e');
    }
    return null;
  }

  /// Query subscriptions collection
  static Future<SubscriptionInfo?> _querySubscriptions(String userId) async {
    try {
      debugPrint('🔍 Checking subscriptions collection (fallback)...');
      final subscriptionsQuery = await _firestore
          .collection('subscriptions')
          .where('userId', isEqualTo: userId)
          .limit(1) // Limit to 1 for faster response
          .get();

      debugPrint('📊 Found ${subscriptionsQuery.docs.length} documents in subscriptions');

      if (subscriptionsQuery.docs.isNotEmpty) {
        final doc = subscriptionsQuery.docs.first;
        final subscriptionData = doc.data();
        
        debugPrint('📄 Subscription data (fallback): $subscriptionData');
        
        return _parseSubscriptionData(subscriptionData, 'subscriptions');
      }
    } catch (e) {
      debugPrint('⚠️ Error querying subscriptions collection: $e');
    }
    return null;
  }

  /// Parse subscription data from Firebase document
  static SubscriptionInfo? _parseSubscriptionData(Map<String, dynamic> subscriptionData, String source) {
    try {
      // Parse with better null handling
      final status = subscriptionData['subscriptionStatus'] as String? ?? 
                    subscriptionData['status'] as String? ?? 'inactive';
      final userRoleStr = subscriptionData['userRole'] as String? ?? subscriptionData['role'] as String?;
      final subscriptionType = subscriptionData['subscriptionType'] as String? ?? subscriptionData['type'] as String? ?? 'monthly';
      final startDate = subscriptionData['startDate'] as Timestamp? ?? subscriptionData['createdAt'] as Timestamp?;
      final expirationDate = subscriptionData['expirationDate'] as Timestamp? ?? 
                            subscriptionData['expiresAt'] as Timestamp? ?? 
                            subscriptionData['nextBillingDate'] as Timestamp?;
      final isTrial = subscriptionData['isTrial'] as bool? ?? subscriptionData['trial'] as bool? ?? false;

      debugPrint('📋 Parsed data from $source - Status: $status, Role: $userRoleStr, Type: $subscriptionType');
      debugPrint('📅 Dates - Start: ${startDate?.toDate()}, Expiration: ${expirationDate?.toDate()}');

      final userRole = _parseUserRole(userRoleStr);
      
      // Determine if subscription is active based on multiple factors
      bool isActive = false;
      if (status == 'active' || status == 'ACTIVE') {
        isActive = true;
      } else if (status == null || status.isEmpty) {
        // If status is null/empty, check if we have valid dates
        if (expirationDate != null && expirationDate.toDate().isAfter(DateTime.now())) {
          isActive = true;
        }
      }
      
      final subscriptionInfo = SubscriptionInfo(
        isActive: isActive,
        userRole: userRole,
        subscriptionType: subscriptionType,
        startDate: startDate?.toDate(),
        expirationDate: expirationDate?.toDate(),
        isTrial: isTrial,
      );

      // Cache the result
      _subscriptions[subscriptionData['userId'] as String] = subscriptionInfo;
      
      debugPrint('✅ Found Firebase subscription from $source: Active=$isActive, Role=$userRole, Type=$subscriptionType');
      debugPrint('   Expiration: ${expirationDate?.toDate()}');
      debugPrint('   Is Expired: ${subscriptionInfo.isExpired}');
      return subscriptionInfo;
    } catch (e) {
      debugPrint('❌ Error parsing subscription data from $source: $e');
      return null;
    }
  }

  /// Check if user has active subscription
  static Future<bool> isUserSubscribed(String userId) async {
    final info = await getSubscriptionInfo(userId);
    return info?.isActive == true && !info!.isExpired;
  }

  /// Check if user has monthly subscription
  static Future<bool> isUserMonthlySubscribed(String userId) async {
    final info = await getSubscriptionInfo(userId);
    return info?.isActive == true && info!.isMonthly && !info.isExpired;
  }

  /// Check if user has active subscription for specific role
  static Future<bool> isUserSubscribedForRole(String userId, UserRole role) async {
    final info = await getSubscriptionInfo(userId);
    return info?.isActive == true && info!.userRole == role && !info.isExpired;
  }

  /// Check if user has access to a specific feature
  static Future<bool> hasFeatureAccess(String userId, String feature, {UserRole? userRole}) async {
    debugPrint('🔍 Checking feature access for user: $userId, feature: $feature');
    
    // Check if user is admin - admins have access to all features
    if (userRole == UserRole.admin) {
      debugPrint('✅ Admin user - granting access to all features');
      return true;
    }
    
    final info = await getSubscriptionInfo(userId);
    
    if (info == null || !info.isActive || info.isExpired) {
      debugPrint('❌ User not subscribed or subscription expired');
      return _hasFreeFeatureAccess(feature);
    }

    debugPrint('✅ User subscribed: Role=${info.userRole}, Type=${info.subscriptionType}');
    return _hasSubscriptionFeatureAccess(userId, feature, info);
  }

  /// Check if user has chat access
  static Future<bool> hasChatAccess(String userId, {UserRole? userRole}) async {
    return await hasFeatureAccess(userId, featureChat, userRole: userRole);
  }

  /// Check if user has profile view access
  static Future<bool> hasProfileViewAccess(String userId, {UserRole? userRole}) async {
    return await hasFeatureAccess(userId, featureProfileView, userRole: userRole);
  }

  /// Check if user has group chat access
  static Future<bool> hasGroupChatAccess(String userId, {UserRole? userRole}) async {
    return await hasFeatureAccess(userId, featureGroupChat, userRole: userRole);
  }

  /// Check if user has broadcast access
  static Future<bool> hasBroadcastAccess(String userId, {UserRole? userRole}) async {
    return await hasFeatureAccess(userId, featureBroadcast, userRole: userRole);
  }

  /// Check if user has event creation access
  static Future<bool> hasEventCreationAccess(String userId, {UserRole? userRole}) async {
    return await hasFeatureAccess(userId, featureEventCreation, userRole: userRole);
  }

  /// Check if user has advanced search access
  static Future<bool> hasAdvancedSearchAccess(String userId, {UserRole? userRole}) async {
    return await hasFeatureAccess(userId, featureAdvancedSearch, userRole: userRole);
  }

  /// Check if user has analytics access
  static Future<bool> hasAnalyticsAccess(String userId, {UserRole? userRole}) async {
    return await hasFeatureAccess(userId, featureAnalytics, userRole: userRole);
  }

  /// Get subscription features for a specific user
  static Future<Map<String, bool>> getSubscriptionFeatures(String userId, {UserRole? userRole}) async {
    // Check if user is admin - admins have access to all features
    if (userRole == UserRole.admin) {
      debugPrint('✅ Admin user - granting all features');
      return {
        featureChat: true,
        featureProfileView: true,
        featureGroupChat: true,
        featureBroadcast: true,
        featureEventCreation: true,
        featureAdvancedSearch: true,
        featureAnalytics: true,
      };
    }
    
    final info = await getSubscriptionInfo(userId);
    
    if (info == null || !info.isActive || info.isExpired) {
      return _getFreeFeatures();
    }

    return _getSubscriptionFeatures(userId, info);
  }

  /// Parse user role from string
  static UserRole _parseUserRole(String? roleStr) {
    if (roleStr == null || roleStr.isEmpty) return UserRole.client;
    
    debugPrint('🔍 Parsing user role from: "$roleStr"');
    
    try {
      // Try exact match first
      for (final role in UserRole.values) {
        if (role.value == roleStr || role.toString().split('.').last == roleStr) {
          debugPrint('✅ Found exact role match: ${role.displayName}');
          return role;
        }
      }
      
      // Try case-insensitive match
      final lowerRoleStr = roleStr.toLowerCase();
      for (final role in UserRole.values) {
        if (role.value.toLowerCase() == lowerRoleStr || 
            role.toString().split('.').last.toLowerCase() == lowerRoleStr) {
          debugPrint('✅ Found case-insensitive role match: ${role.displayName}');
          return role;
        }
      }
      
      // Try partial matches
      if (lowerRoleStr.contains('artist')) {
        debugPrint('✅ Found partial match for artist');
        return UserRole.serviceProvider;
      }   else if (lowerRoleStr.contains('admin')) {
        debugPrint('✅ Found partial match for admin');
        return UserRole.admin;
      }
      
      debugPrint('⚠️ No role match found, defaulting to user');
      return UserRole.client;
    } catch (e) {
      debugPrint('❌ Error parsing user role: $e');
      return UserRole.client;
    }
  }

  /// Check if feature is available for free users
  static bool _hasFreeFeatureAccess(String feature) {
    // Note: This method is called when user has no subscription
    // Admin access is handled in hasFeatureAccess method above
    switch (feature) {
      case featureChat:
        return false; // Chat requires subscription
      case featureProfileView:
        return false; // Full profile view requires subscription
      case featureGroupChat:
        return false; // Group chat requires subscription
      case featureBroadcast:
        return false; // Broadcast requires subscription
      case featureEventCreation:
        return false; // Event creation requires subscription
      case featureAdvancedSearch:
        return false; // Advanced search requires subscription
      case featureAnalytics:
        return false; // Analytics requires subscription
      case featureExperience:
        return true; // Experience is free for all users
      case featureGallery:
        return true; // Gallery is free for all users
      default:
        return false;
    }
  }

  /// Check if feature is available for subscribed users based on role and subscription type
  static bool _hasSubscriptionFeatureAccess(String userId, String feature, SubscriptionInfo info) {
    // Basic features available to all subscribers
    switch (feature) {
      case featureChat:
        return true; // All subscribers can chat
      case featureProfileView:
        return true; // All subscribers can view full profiles
      case featureGroupChat:
        return true; // All subscribers can use group chat
      case featureBroadcast:
        return true; // All subscribers can broadcast
      case featureEventCreation:
        return true; // All subscribers can create events
      case featureAdvancedSearch:
        return true; // All subscribers get advanced search
      case featureAnalytics:
        // Analytics limited to organizers and admins
        return                info.userRole == UserRole.admin;
      case featureExperience:
        return true; // Experience is free for all users
      case featureGallery:
        return true; // Gallery is free for all users
      default:
        return false;
    }
  }

  /// Get free features map
  static Map<String, bool> _getFreeFeatures() {
    return {
      featureChat: false,
      featureProfileView: false,
      featureGroupChat: false,
      featureBroadcast: false,
      featureEventCreation: false,
      featureAdvancedSearch: false,
      featureAnalytics: false,
      featureExperience: true,
      featureGallery: true,
    };
  }

  /// Get subscription features map based on user role and subscription type
  static Map<String, bool> _getSubscriptionFeatures(String userId, SubscriptionInfo info) {
    return {
      featureChat: true,
      featureProfileView: true,
      featureGroupChat: true,
      featureBroadcast: info.userRole == UserRole.admin, // Admin only for broadcast
      featureEventCreation: true,
      featureAdvancedSearch: true,
      featureAnalytics: info.userRole == UserRole.admin,
      featureExperience: true,
      featureGallery: true,
    };
  }

  /// Get feature display name
  static String getFeatureDisplayName(String feature) {
    switch (feature) {
      case featureChat:
        return 'Chat with Users';
      case featureProfileView:
        return 'View Full Profiles';
      case featureGroupChat:
        return 'Group Chat';
      case featureBroadcast:
        return 'Broadcast Messages';
      case featureEventCreation:
        return 'Create Events';
      case featureAdvancedSearch:
        return 'Advanced Search';
      case featureAnalytics:
        return 'Analytics Dashboard';
      case featureExperience:
        return 'View Experience';
      case featureGallery:
        return 'View Gallery';
      default:
        return 'Unknown Feature';
    }
  }

  /// Get feature description
  static String getFeatureDescription(String feature) {
    switch (feature) {
      case featureChat:
        return 'Connect and communicate with other users through private messages';
      case featureProfileView:
        return 'View complete profile information including contact details and calendar';
      case featureGroupChat:
        return 'Create and participate in group conversations';
      case featureBroadcast:
        return 'Send messages to multiple users at once';
      case featureEventCreation:
        return 'Create and manage your own events';
      case featureAdvancedSearch:
        return 'Use advanced filters and search options';
      case featureAnalytics:
        return 'Access detailed analytics and insights';
      case featureExperience:
        return 'View artist experience and work history';
      case featureGallery:
        return 'View artist portfolio and gallery';
      default:
        return 'Feature description not available';
    }
  }

  /// Debug method to manually set subscription status for testing
  static void setManualSubscriptionStatus(String userId, {
    required bool isActive,
    required UserRole userRole,
    required String subscriptionType,
    DateTime? startDate,
    DateTime? expirationDate,
    bool isTrial = false,
  }) {
    final subscriptionInfo = SubscriptionInfo(
      isActive: isActive,
      userRole: userRole,
      subscriptionType: subscriptionType,
      startDate: startDate ?? DateTime.now(),
      expirationDate: expirationDate ?? DateTime.now().add(const Duration(days: 30)),
      isTrial: isTrial,
    );

    _subscriptions[userId] = subscriptionInfo;
    
    debugPrint('🔧 MANUAL: Subscription set for user $userId: Active=$isActive, Role=$userRole, Type=$subscriptionType');
    debugPrint('   Start: ${subscriptionInfo.startDate}, Expiration: ${subscriptionInfo.expirationDate}');
    debugPrint('   Is Expired: ${subscriptionInfo.isExpired}');
  }

  /// Debug method to check all subscription data for a user
  static Future<void> debugUserSubscription(String userId) async {
    debugPrint('🔍 DEBUG: Checking all subscription data for user: $userId');
    
    try {
      // Check subscription_status collection
      final statusQuery = await _firestore
          .collection('subscription_status')
          .where('userId', isEqualTo: userId)
          .get();
      
      debugPrint('📊 subscription_status collection: ${statusQuery.docs.length} documents');
      for (int i = 0; i < statusQuery.docs.length; i++) {
        final doc = statusQuery.docs[i];
        debugPrint('📄 Document $i: ${doc.data()}');
      }
      
      // Check subscriptions collection
      final subscriptionsQuery = await _firestore
          .collection('subscriptions')
          .where('userId', isEqualTo: userId)
          .get();
      
      debugPrint('📊 subscriptions collection: ${subscriptionsQuery.docs.length} documents');
      for (int i = 0; i < subscriptionsQuery.docs.length; i++) {
        final doc = subscriptionsQuery.docs[i];
        debugPrint('📄 Document $i: ${doc.data()}');
      }
      
      // Check if user document exists
      final userDoc = await _firestore
          .collection('users')
          .doc(userId)
          .get();
      
      debugPrint('👤 User document exists: ${userDoc.exists}');
      if (userDoc.exists) {
        debugPrint('📄 User data: ${userDoc.data()}');
      }
      
    } catch (e) {
      debugPrint('❌ Error in debugUserSubscription: $e');
    }
  }

  /// Clear all subscriptions (for testing or logout)
  static void clearAllSubscriptions() {
    _subscriptions.clear();
    debugPrint('🧹 All subscriptions cleared');
  }
} 
