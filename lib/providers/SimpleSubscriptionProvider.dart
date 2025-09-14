import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../services/simple_revenuecat_service.dart';

class SimpleSubscriptionProvider extends ChangeNotifier {
  final SimpleRevenueCatService _service = SimpleRevenueCatService.instance;

  bool _isLoading = false;
  bool _hasActiveSubscription = false;
  String? _error;
  List<Package> _availablePackages = [];
  Map<String, dynamic>? _subscriptionInfo;

  // Getters
  bool get isLoading => _isLoading;
  bool get hasActiveSubscription => _hasActiveSubscription;
  String? get error => _error;
  List<Package> get availablePackages => _availablePackages;
  Map<String, dynamic>? get subscriptionInfo => _subscriptionInfo;

  /// Initialize the provider
  Future<void> initialize(String userId, String userRole) async {
    _setLoading(true);
    _clearError();

    try {
      await _service.initialize();
      await _service.setUserId(userId);
      await loadPackagesForRole(userRole);
      await checkSubscriptionStatus();

      debugPrint('✅ Subscription provider initialized');
    } catch (e) {
      _setError(_getUserFriendlyErrorMessage(e));
    } finally {
      _setLoading(false);
    }
  }

  /// Load available packages for user role
  Future<void> loadPackagesForRole(String userRole) async {
    try {
      _availablePackages = await _service.getPackagesForRole(userRole);
      notifyListeners();
    } catch (e) {
      _setError(_getUserFriendlyErrorMessage(e));
    }
  }

  /// Check current subscription status
  Future<void> checkSubscriptionStatus() async {
    try {
      _hasActiveSubscription = await _service.hasActiveSubscription();
      _subscriptionInfo = await _service.getSubscriptionInfo();
      notifyListeners();
    } catch (e) {
      _setError(_getUserFriendlyErrorMessage(e));
    }
  }

  /// Purchase a package
  Future<bool> purchasePackage(Package package) async {
    _setLoading(true);
    _clearError();

    try {
      final success = await _service.purchasePackage(package);

      if (success) {
        await checkSubscriptionStatus();
      }

      return success;
    } catch (e) {
      _setError(_getUserFriendlyErrorMessage(e));
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Restore purchases
  Future<bool> restorePurchases() async {
    _setLoading(true);
    _clearError();

    try {
      final success = await _service.restorePurchases();

      if (success) {
        await checkSubscriptionStatus();
      } else {
        _setError('No purchases found to restore');
      }

      return success;
    } catch (e) {
      _setError(_getUserFriendlyErrorMessage(e));
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Get package for current user role
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    debugPrint('❌ Error: $error');
    notifyListeners();
  }

  void _clearError() {
    _error = null;
  }

  void clearError() {
    _clearError();
    notifyListeners();
  }

  /// Get user-friendly error message
  String _getUserFriendlyErrorMessage(dynamic error) {
    if (error is PlatformException) {
      final errorCode = PurchasesErrorHelper.getErrorCode(error);
      
      switch (errorCode) {
        case PurchasesErrorCode.purchaseNotAllowedError:
          return 'Premium features are not available on this device. Please try on a different device or contact our support team.';
        case PurchasesErrorCode.storeProblemError:
          return 'The app store is temporarily unavailable. Please try again in a few minutes.';
        case PurchasesErrorCode.networkError:
        case PurchasesErrorCode.offlineConnectionError:
          return 'Please check your internet connection and try again.';
        case PurchasesErrorCode.operationAlreadyInProgressError:
          return 'Please wait while we process your request.';
        case PurchasesErrorCode.ineligibleError:
          return 'This premium feature is not available for your account.';
        case PurchasesErrorCode.productAlreadyPurchasedError:
          return 'You already have access to this premium feature.';
        default:
          return 'We\'re having trouble loading premium options. Please try again later.';
      }
    }
    
    // For non-PlatformException errors
    return 'We\'re having trouble loading premium options. Please try again later.';
  }
}
