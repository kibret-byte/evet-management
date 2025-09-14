import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/SimpleSubscriptionProvider.dart';
import '../providers/auth_provider.dart';
import '../models/user_role.dart';
import '../widgets/common/subscription_dialog.dart';
import 'safe_context.dart';

/// Utility class for checking premium access throughout the app
class PremiumAccessChecker {
  /// Check if user has premium access (static method for easy access)
  static Future<bool> hasPremiumAccess(BuildContext context) async {
    try {
      // Check if user is admin - admins have access to all features
      final userRole = Provider.of<AuthProviderAuth>(context, listen: false).userRole;
      if (userRole == UserRole.admin) {
        return true; // Admin has access to all features
      }

      final provider = context.read<SimpleSubscriptionProvider>();
      return provider.hasActiveSubscription;
    } catch (e) {
      return false;
    }
  }

  /// Check if user has premium access for a specific feature
  static Future<bool> hasPremiumFeature(BuildContext context, String featureId) async {
    try {
      // Check if user is admin - admins have access to all features
      final userRole = Provider.of<AuthProviderAuth>(context, listen: false).userRole;
      if (userRole == UserRole.admin) {
        debugPrint('✅ Admin user - granting access to feature: $featureId');
        return true; // Admin has access to all features
      }

      final provider = context.read<SimpleSubscriptionProvider>();
      return provider.hasActiveSubscription;
    } catch (e) {
      debugPrint('Error checking premium feature access: $e');
      return false;
    }
  }

  /// Check if full version is purchased (static method)
  static Future<bool> checkFullVersionPurchased(BuildContext context) async {
    try {
      final provider = context.read<SimpleSubscriptionProvider>();
      return provider.hasActiveSubscription;
    } catch (e) {
      debugPrint('Error checking full version: $e');
      return false;
    }
  }

  /// Show premium upgrade dialog when access is denied
  static Future<void> showPremiumUpgradeDialog(
      BuildContext context, {
        String title = 'Premium Feature',
        String message = 'This feature requires a premium subscription.',
        String? featureId,
      }) {
    return SubscriptionDialog.show(
      context,
      title: title,
      message: message,
      featureName: featureId != null ? _getFeatureDisplayName(featureId) : null,
    );
  }

  /// Show premium overlay for locked features
  static Widget buildPremiumOverlay({
    required Widget child,
    required String featureName,
    VoidCallback? onUpgradeTap,
  }) {
    return Stack(
      children: [
        child,
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.7),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.lock,
                    color: Colors.white,
                    size: 48,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '$featureName is a Premium Feature',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Upgrade to unlock this feature',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: onUpgradeTap,
                    icon: const Icon(Icons.star),
                    label: const Text('Upgrade to Premium'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Check premium access and show dialog if denied
  static Future<bool> checkAccessAndShowDialog(
      BuildContext context, {
        String title = 'Premium Feature',
        String message = 'This feature requires a premium subscription.',
        String? featureId,
      }) async {
    // Check if user is admin - admins have access to all features
    final userRole = Provider.of<AuthProviderAuth>(context, listen: false).userRole;
    if (userRole == UserRole.admin) {
      return true; // Admin has access to all features
    }

    final hasAccess = await hasPremiumAccess(context);
    if (!hasAccess) {
      await SafeContext.safeShowDialog(
        context,
        (context) => SubscriptionDialog(
          title: title,
          message: message,
          featureName: featureId != null ? _getFeatureDisplayName(featureId) : null,
        ),
      );
    }
    return hasAccess;
  }

  /// Check premium access and show overlay if denied
  static Future<bool> checkAccessAndShowOverlay(
      BuildContext context, {
        required Widget child,
        required String featureName,
        String? featureId,
      }) async {
    // Check if user is admin - admins have access to all features
    final userRole = Provider.of<AuthProviderAuth>(context, listen: false).userRole;
    if (userRole == UserRole.admin) {
      return true; // Admin has access to all features
    }

    final hasAccess = await hasPremiumAccess(context);
    if (!hasAccess) {
      // Show subscription dialog instead of overlay
      await SafeContext.safeShowDialog(
        context,
        (context) => SubscriptionDialog(
          title: '$featureName Feature Locked',
          message: '$featureName is a premium feature. Subscribe now to unlock this feature!',
          featureName: featureId != null ? _getFeatureDisplayName(featureId) : featureName,
        ),
      );
    }
    return hasAccess;
  }

  /// Navigate to subscription screen
  static void _navigateToSubscription(BuildContext context) {
    // You can customize this based on your navigation setup
    final userRole = Provider.of<AuthProviderAuth>(context, listen: false).userRole ?? UserRole.client;
    SafeContext.of(context).navigateToNamed('/subscription');
  }

  /// Get premium status as a stream (simplified for SimpleSubscriptionProvider)
  static Stream<bool> streamPremiumStatus(BuildContext context) async* {
    final provider = context.read<SimpleSubscriptionProvider>();
    // Since SimpleSubscriptionProvider doesn't have a stream, we'll check periodically
    while (true) {
      yield provider.hasActiveSubscription;
      await Future.delayed(const Duration(seconds: 5)); // Check every 5 seconds
    }
  }

  /// Check if user is in trial period (SimpleSubscriptionProvider doesn't support trials)
  static Future<bool> isInTrial(BuildContext context) async {
    // SimpleSubscriptionProvider doesn't support trial periods
    return false;
  }

  /// Check if subscription will expire soon (SimpleSubscriptionProvider doesn't track expiration)
  static Future<bool> willExpireSoon(BuildContext context) async {
    try {
      final provider = context.read<SimpleSubscriptionProvider>();
      final subscriptionInfo = provider.subscriptionInfo;

      if (subscriptionInfo != null && subscriptionInfo['expirationDate'] != null) {
        final expirationDate = subscriptionInfo['expirationDate'] as DateTime;
        final daysUntilExpiration = expirationDate.difference(DateTime.now()).inDays;
        return daysUntilExpiration <= 7; // Consider "soon" as 7 days or less
      }

      return false;
    } catch (e) {
      debugPrint('Error checking expiration status: $e');
      return false;
    }
  }

  /// Get days until expiration
  static Future<int?> getDaysUntilExpiration(BuildContext context) async {
    try {
      final provider = context.read<SimpleSubscriptionProvider>();
      final subscriptionInfo = provider.subscriptionInfo;

      if (subscriptionInfo != null && subscriptionInfo['expirationDate'] != null) {
        final expirationDate = subscriptionInfo['expirationDate'] as DateTime;
        return expirationDate.difference(DateTime.now()).inDays;
      }

      return null;
    } catch (e) {
      debugPrint('Error getting expiration days: $e');
      return null;
    }
  }

  /// Restore purchases (using SimpleSubscriptionProvider)
  static Future<bool> restorePurchases(BuildContext context) async {
    try {
      final provider = context.read<SimpleSubscriptionProvider>();
      return await provider.restorePurchases();
    } catch (e) {
      debugPrint('Error restoring purchases: $e');
      return false;
    }
  }

  /// Show recovery dialog with user ID input (simplified for SimpleSubscriptionProvider)
  static Future<bool> showRecoveryDialog(BuildContext context) async {
    // For SimpleSubscriptionProvider, we'll just do a simple restore
    try {
      final success = await restorePurchases(context);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Purchases restored successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No purchases found to restore.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return success;
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error restoring purchases: $e'),
          backgroundColor: Colors.red,
        ),
      );
      return false;
    }
  }

  /// Show recovery options dialog (simplified)
  static Future<bool> showRecoveryOptionsDialog(BuildContext context) async {
    return await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.restore, color: Colors.blue),
            SizedBox(width: 8),
            Text('Restore Purchases'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'This will restore any previous purchases made with this account.',
              style: TextStyle(fontSize: 16),
            ),
            SizedBox(height: 16),
            Text(
              'Make sure you are logged in with the same account used for the original purchase.',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => SafeContext.safePop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              SafeContext.safePop(context);
              final success = await restorePurchases(context);
              if (success) {
                SafeContext.safeShowSnackBar(context, 'Purchases recovered successfully!');
              }
            },
            child: const Text('Current User'),
          ),
          ElevatedButton(
            onPressed: () async {
              SafeContext.safePop(context);
              final success = await restorePurchases(context);
              if (success) {
                SafeContext.safeShowSnackBar(context, 'Purchases recovered successfully!');
              }
            },
            child: const Text('Custom User ID'),
          ),
        ],
      ),
    ) ?? false;
  }

  /// Get feature display name
  static String _getFeatureDisplayName(String featureId) {
    switch (featureId) {
      case 'chat':
        return 'Chat';
      case 'group_chat':
        return 'Group Chat';
      case 'broadcast':
        return 'Broadcast';
      case 'event_creation':
        return 'Event Creation';
      case 'analytics':
        return 'Analytics';
      case 'profile_view':
        return 'Profile View';
      case 'advanced_search':
        return 'Advanced Search';
      default:
        return 'Premium Feature';
    }
  }
}

/// Extension for BuildContext to add premium access methods
extension PremiumAccessExtension on BuildContext {
  /// Check if user has premium access
  Future<bool> hasPremiumAccess() => PremiumAccessChecker.hasPremiumAccess(this);

  /// Check if user has premium access for a specific feature
  Future<bool> hasPremiumFeature(String featureId) => PremiumAccessChecker.hasPremiumFeature(this, featureId);

  /// Check if full version is purchased
  Future<bool> checkFullVersionPurchased() => PremiumAccessChecker.checkFullVersionPurchased(this);

  /// Check premium access and show dialog if denied
  Future<bool> checkAccessAndShowDialog({
    String title = 'Premium Feature',
    String message = 'This feature requires a premium subscription.',
    String? featureId,
  }) => PremiumAccessChecker.checkAccessAndShowDialog(
    this,
    title: title,
    message: message,
    featureId: featureId,
  );

  /// Get premium status as a stream
  Stream<bool> streamPremiumStatus() => PremiumAccessChecker.streamPremiumStatus(this);

  /// Restore purchases
  Future<bool> restorePurchases() => PremiumAccessChecker.restorePurchases(this);

  /// Show recovery dialog
  Future<bool> showRecoveryDialog() => PremiumAccessChecker.showRecoveryDialog(this);

  /// Show recovery options dialog
  Future<bool> showRecoveryOptionsDialog() => PremiumAccessChecker.showRecoveryOptionsDialog(this);

  /// Navigate to subscription screen
  static void navigateToSubscription(BuildContext context) {
    // Navigate to subscription screen
    SafeContext.of(context).navigateToNamed('/subscription');
  }
}
