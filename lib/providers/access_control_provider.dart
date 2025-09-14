import 'package:flutter/foundation.dart';
import '../services/access_control_service.dart';
import '../models/user_role.dart';
import 'package:flutter/widgets.dart';
import '../utils/app_disposal_manager.dart';

class AccessControlProvider with ChangeNotifier, ProviderDisposableMixin {
  String? _currentUserId;
  bool _isLoading = false;
  String? _error;
  
  // Cached subscription data
  SubscriptionInfo? _cachedSubscriptionInfo;
  Map<String, bool> _cachedFeatureAccess = {};
  bool _isInitialized = false;

  // Getters
  String? get currentUserId => _currentUserId;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isInitialized => _isInitialized;

  // Feature access getters - using cached values
  bool get hasChatAccess => _cachedFeatureAccess[AccessControlService.featureChat] ?? false;
  bool get hasProfileViewAccess => _cachedFeatureAccess[AccessControlService.featureProfileView] ?? false;
  bool get hasGroupChatAccess => _cachedFeatureAccess[AccessControlService.featureGroupChat] ?? false;
  bool get hasBroadcastAccess => _cachedFeatureAccess[AccessControlService.featureBroadcast] ?? false;
  bool get hasEventCreationAccess => _cachedFeatureAccess[AccessControlService.featureEventCreation] ?? false;
  bool get hasAdvancedSearchAccess => _cachedFeatureAccess[AccessControlService.featureAdvancedSearch] ?? false;
  bool get hasAnalyticsAccess => _cachedFeatureAccess[AccessControlService.featureAnalytics] ?? false;
  bool get hasExperienceAccess => _cachedFeatureAccess[AccessControlService.featureExperience] ?? false;
  bool get hasGalleryAccess => _cachedFeatureAccess[AccessControlService.featureGallery] ?? false;

  // Subscription status getters
  bool get hasActiveSubscription => _cachedSubscriptionInfo?.isActive == true && !_cachedSubscriptionInfo!.isExpired;
  bool get isSubscriptionExpired => !hasActiveSubscription;
  bool get isMonthlySubscribed => _cachedSubscriptionInfo?.isActive == true && _cachedSubscriptionInfo!.isMonthly && !_cachedSubscriptionInfo!.isExpired;
  
  // Get subscription info
  SubscriptionInfo? get subscriptionInfo => _cachedSubscriptionInfo;

  /// Initialize access control for a user
  Future<void> initialize(String userId, {UserRole? userRole}) async {
    if (_currentUserId == userId && _isInitialized) {
      debugPrint('🔧 AccessControlProvider already initialized for user: $userId');
      return;
    }

    _currentUserId = userId;
    _isLoading = true;
    _error = null;
    
    // Notify listeners immediately to show loading state
    notifyListeners();

    try {
      await _loadSubscriptionData(userRole: userRole);
      _isInitialized = true;
      debugPrint('🔧 AccessControlProvider initialized for user: $userId');
    } catch (e) {
      _error = e.toString();
      debugPrint('❌ Error initializing AccessControlProvider: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load subscription data from Firebase
  Future<void> _loadSubscriptionData({UserRole? userRole}) async {
    if (_currentUserId == null) return;

    try {
      // Check if user is admin first
      if (userRole == UserRole.admin) {
        debugPrint('✅ Admin user - granting access to all features');
        final features = [
          AccessControlService.featureChat,
          AccessControlService.featureProfileView,
          AccessControlService.featureGroupChat,
          AccessControlService.featureBroadcast,
          AccessControlService.featureEventCreation,
          AccessControlService.featureAdvancedSearch,
          AccessControlService.featureAnalytics,
        ];

        // Admin has access to all features
        for (final feature in features) {
          _cachedFeatureAccess[feature] = true;
        }
        return;
      }

      // Get subscription info for non-admin users
      _cachedSubscriptionInfo = await AccessControlService.getSubscriptionInfo(_currentUserId!);
      
      // If we have subscription info, check feature access in parallel
      if (_cachedSubscriptionInfo != null) {
        final features = [
          AccessControlService.featureChat,
          AccessControlService.featureProfileView,
          AccessControlService.featureGroupChat,
          AccessControlService.featureBroadcast,
          AccessControlService.featureEventCreation,
          AccessControlService.featureAdvancedSearch,
          AccessControlService.featureAnalytics,
        ];

        // Check feature access in parallel for better performance
        final featureFutures = features.map((feature) async {
          final hasAccess = await AccessControlService.hasFeatureAccess(_currentUserId!, feature, userRole: userRole);
          return MapEntry(feature, hasAccess);
        });

        final featureResults = await Future.wait(featureFutures);
        _cachedFeatureAccess.addAll(Map.fromEntries(featureResults));
      } else {
        // No subscription info, set all features to false
        final features = [
          AccessControlService.featureChat,
          AccessControlService.featureProfileView,
          AccessControlService.featureGroupChat,
          AccessControlService.featureBroadcast,
          AccessControlService.featureEventCreation,
          AccessControlService.featureAdvancedSearch,
          AccessControlService.featureAnalytics,
        ];

        for (final feature in features) {
          _cachedFeatureAccess[feature] = false;
        }
      }
    } catch (e) {
      debugPrint('❌ Error loading subscription data: $e');
      _error = 'Failed to load subscription data: $e';
      rethrow;
    }
  }

  /// Refresh subscription data
  Future<void> refresh({UserRole? userRole}) async {
    if (_currentUserId != null) {
      await _loadSubscriptionData(userRole: userRole);
      notifyListeners();
    }
  }

  /// Clear cached data
  void clearCache() {
    _cachedSubscriptionInfo = null;
    _cachedFeatureAccess.clear();
    _isInitialized = false;
    notifyListeners();
  }

  /// Check if user has access to a specific feature
  bool hasFeatureAccess(String feature) {
    return _cachedFeatureAccess[feature] ?? false;
  }

  /// Get all feature access status
  Map<String, bool> getAllFeatureAccess() {
    return Map.unmodifiable(_cachedFeatureAccess);
  }

  /// Set subscription status for current user
  void setSubscriptionStatus({
    required bool isActive,
    required UserRole userRole,
    required String subscriptionType,
    DateTime? startDate,
    DateTime? expirationDate,
    bool isTrial = false,
  }) {
    if (_currentUserId == null) {
      debugPrint('❌ No current user ID set');
      return;
    }

    AccessControlService.setSubscriptionStatus(
      userId: _currentUserId!,
      isActive: isActive,
      userRole: userRole,
      subscriptionType: subscriptionType,
      startDate: startDate,
      expirationDate: expirationDate,
      isTrial: isTrial,
    );
    
    // Update cached data
    _cachedSubscriptionInfo = SubscriptionInfo(
      isActive: isActive,
      userRole: userRole,
      subscriptionType: subscriptionType,
      startDate: startDate ?? DateTime.now(),
      expirationDate: expirationDate,
      isTrial: isTrial,
    );
    
    debugPrint('🔧 Subscription status updated for user: $_currentUserId');
    notifyListeners();
  }

  /// Dispose of all resources when the provider is no longer needed
  @override
  void dispose() {
    debugPrint('🔄 Disposing AccessControlProvider resources');
    
    // Clear data
    _currentUserId = null;
    _isLoading = false;
    _error = null;
    _cachedSubscriptionInfo = null;
    _cachedFeatureAccess.clear();
    _isInitialized = false;
    
    // Dispose of all registered resources
    disposeAppResources();
    
    debugPrint('✅ AccessControlProvider resources disposed successfully');
    super.dispose();
  }
} 
