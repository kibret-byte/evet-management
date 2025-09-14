import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../config/revenucat_config.dart';

class SimpleRevenueCatService {
  static final SimpleRevenueCatService _instance = SimpleRevenueCatService._internal();
  static SimpleRevenueCatService get instance => _instance;
  SimpleRevenueCatService._internal();

  bool _isInitialized = false;

  /// Initialize RevenueCat
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Choose API key based on platform
      String apiKey = Platform.isAndroid
          ? RevenueCatConfig.androidApiKey
          : RevenueCatConfig.iosApiKey;
      debugPrint('✅ RevenueCat initialized successfully :$apiKey');
      // Configure RevenueCat
      await Purchases.configure(PurchasesConfiguration(apiKey));

      _isInitialized = true;
      debugPrint('✅ RevenueCat initialized successfully');
    } catch (e) {
      debugPrint('❌ RevenueCat initialization failed: $e');
      throw Exception('Failed to initialize RevenueCat: $e');
    }
  }

  /// Set user ID
  Future<void> setUserId(String userId) async {
    try {
      await Purchases.logIn(userId);
      debugPrint('✅ User logged in: $userId');
    } catch (e) {
      debugPrint('❌ Failed to set user ID: $e');
      throw Exception('Failed to set user ID: $e');
    }
  }

  /// Get available packages for user role
  // Future<List<Package>> getPackagesForRole(String userRole) async {
  //   try {
  //     final offerings = await Purchases.getOfferings();
  //
  //     if (offerings.current == null) {
  //       debugPrint('❌ No offerings available');
  //       return [];
  //     }
  //
  //     final packages = offerings.current!.availablePackages;
  //     List<Package> rolePackages = [];
  //
  //     // Filter packages based on user role
  //     for (final package in packages) {
  //       final productId = package.storeProduct.identifier;
  //       rolePackages.add(package);
  //
  //       if (userRole.toLowerCase() == 'client' && productId == RevenueCatConfig.clientMonthlyPlan) {
  //         rolePackages.add(package);
  //       } else if (userRole.toLowerCase() == 'serviceprovider' && productId == RevenueCatConfig.providerMonthlyPlan) {
  //         rolePackages.add(package);
  //       }
  //     }
  //
  //     debugPrint('✅ Found ${rolePackages.length} packages for role: $userRole');
  //     return rolePackages;
  //   } catch (e) {
  //     debugPrint('❌ Failed to get packages: $e');
  //     throw Exception('Failed to get packages: $e');
  //   }
  // }
  // Future<List<Package>> getPackagesForRole(String userRole) async {
  //   try {
  //     debugPrint('🔍 Fetching offerings for role: $userRole');
  //
  //     final offerings = await Purchases.getOfferings();
  //
  //     debugPrint('Offerings: $offerings');
  //
  //
  //     if (offerings.current == null) {
  //       debugPrint('❌ No offerings available from RevenueCat');
  //       return [];
  //     }
  //
  //     final packages = offerings.current!.availablePackages;
  //     debugPrint('📦 Total available packages: ${packages.length}');
  //
  //     List<Package> rolePackages = [];
  //
  //     for (final package in packages) {
  //       final productId = package.storeProduct.identifier;
  //       debugPrint('➡️ Checking package prouduct id: $productId');
  //
  //       // Always log what happens with each package
  //       if (userRole.toLowerCase() == 'client') {
  //         if (productId == RevenueCatConfig.clientMonthlyPlan) {
  //           debugPrint('✅ Added Client package: $productId');
  //           rolePackages.add(package);
  //         } else {
  //           debugPrint('⏭️ Skipped (not a client package): $productId');
  //         }
  //       } else if (userRole.toLowerCase() == 'serviceprovider') {
  //         if (productId == RevenueCatConfig.providerMonthlyPlan) {
  //           debugPrint('✅ Added Service Provider package: $productId');
  //           rolePackages.add(package);
  //         } else {
  //           debugPrint('⏭️ Skipped (not a provider package): $productId');
  //         }
  //       } else {
  //         debugPrint('⚠️ Unknown role "$userRole". Package not added: $productId');
  //       }
  //     }
  //
  //     debugPrint('🎯 Final packages count for role "$userRole": ${rolePackages.length}');
  //     return rolePackages;
  //   } catch (e, stack) {
  //     debugPrint('❌ Failed to get packages: $e');
  //     debugPrint('🛠 Stack trace: $stack');
  //     throw Exception('Failed to get packages: $e');
  //   }
  // }

  Future<List<Package>> getPackagesForRole(String userRole) async {
    try {
      debugPrint('🔍 Fetching offerings for role: $userRole');

      final offerings = await Purchases.getOfferings();

      debugPrint('Offerings: $offerings');

      if (offerings.current == null) {
        debugPrint('❌ No offerings available from RevenueCat');
        return [];
      }

      final packages = offerings.current!.availablePackages;
      debugPrint('📦 Total available packages: ${packages.length}');

      List<Package> rolePackages = [];

      for (final package in packages) {
        final product = package.storeProduct;
        final productId = product.identifier;
        final productTitle = product.title;
        final productDescription = product.description;
        final productPrice = product.price;
        final productCurrency = product.currencyCode;

        debugPrint('➡️ Checking package:');
        debugPrint('   Product ID: $productId');
        debugPrint('   Title: $productTitle');
        debugPrint('   Description: $productDescription');
        debugPrint('   Price: $productPrice $productCurrency');

        // Log entitlement info
        final entitlementIds = package.storeProduct.introductoryPrice != null
            ? ['Intro: ${package.storeProduct.introductoryPrice}']
            : [];
        debugPrint('   Entitlements: $entitlementIds');
        // rolePackages.add(package);

        // Role-specific checks
        if (userRole.toLowerCase() == 'client') {
          if (productId == RevenueCatConfig.clientMonthlyPlan) {
            debugPrint('✅ Added Client package: $productId');
            rolePackages.add(package);
          } else {
            debugPrint('⏭️ Skipped (not a client package): $productId');
          }
        } else if (userRole.toLowerCase() == 'serviceprovider') {
          if (productId == RevenueCatConfig.providerMonthlyPlan) {
            debugPrint('✅ Added Service Provider package: $productId');
            rolePackages.add(package);
          } else {
            debugPrint('⏭️ Skipped (not a provider package): $productId');
          }
        } else {
          debugPrint('⚠️ Unknown role "$userRole". Package not added: $productId');
        }
      }

      debugPrint('🎯 Final packages count for role "$userRole": ${rolePackages.length}');
      // Fetch user entitlements
      final customerInfo = await Purchases.getCustomerInfo();
      final entitlements = customerInfo.entitlements.all;
      debugPrint('🔍 Entitlement check:');
      entitlements.forEach((key, entitlement) {
        debugPrint('   ID: $key');
        debugPrint('      Is Active: ${entitlement.isActive}');
        debugPrint('      Will Renew: ${entitlement.willRenew}');
        debugPrint('      Latest Purchase Date: ${entitlement.latestPurchaseDate}');
        debugPrint('      Product Identifier: ${entitlement.productIdentifier}');
      });
      return rolePackages;
    } catch (e, stack) {
      debugPrint('❌ Failed to get packages: $e');
      debugPrint('🛠 Stack trace: $stack');
      throw Exception('Failed to get packages: $e');
    }
  }


  /// Purchase a package
  Future<bool> purchasePackage(Package package) async {
    try {
      debugPrint('🛒 Starting purchase: ${package.storeProduct.identifier}');

      final customerInfo = await Purchases.purchasePackage(package);

      // Check if purchase was successful
      final hasEntitlement = _checkEntitlements(customerInfo);

      if (hasEntitlement) {
        debugPrint('✅ Purchase successful');
        return true;
      } else {
        debugPrint('❌ Purchase failed - no entitlements');
        return false;
      }
    } catch (e) {
      debugPrint('❌ Purchase failed: $e');
      return false;
    }
  }

  /// Check if user has active subscription
  Future<bool> hasActiveSubscription() async {
    try {
      final customerInfo = await Purchases.getCustomerInfo();
      return _checkEntitlements(customerInfo);
    } catch (e) {
      debugPrint('❌ Failed to check subscription: $e');
      return false;
    }
  }

  /// Check if user has specific entitlement
  Future<bool> hasEntitlement(String entitlementId) async {
    try {
      final customerInfo = await Purchases.getCustomerInfo();
      final entitlement = customerInfo.entitlements.active[entitlementId];
      return entitlement?.isActive ?? false;
    } catch (e) {
      debugPrint('❌ Failed to check entitlement: $e');
      return false;
    }
  }

  /// Restore purchases
  Future<bool> restorePurchases() async {
    try {
      debugPrint('🔄 Restoring purchases...');

      final customerInfo = await Purchases.restorePurchases();
      final hasEntitlement = _checkEntitlements(customerInfo);

      if (hasEntitlement) {
        debugPrint('✅ Purchases restored successfully');
        return true;
      } else {
        debugPrint('ℹ️ No purchases to restore');
        return false;
      }
    } catch (e) {
      debugPrint('❌ Restore failed: $e');
      return false;
    }
  }

  /// Get subscription info
  Future<Map<String, dynamic>?> getSubscriptionInfo() async {
    try {
      final customerInfo = await Purchases.getCustomerInfo();

      // Check for client entitlement
      final clientEntitlement = customerInfo.entitlements.active[RevenueCatConfig.clientEntitlement];
      if (clientEntitlement?.isActive == true) {
        return {
          'type': 'client',
          'productId': clientEntitlement!.productIdentifier,
          'expirationDate': clientEntitlement.expirationDate,
          'isActive': true,
        };
      }

      // Check for provider entitlement
      final providerEntitlement = customerInfo.entitlements.active[RevenueCatConfig.providerEntitlement];
      if (providerEntitlement?.isActive == true) {
        return {
          'type': 'provider',
          'productId': providerEntitlement!.productIdentifier,
          'expirationDate': providerEntitlement.expirationDate,
          'isActive': true,
        };
      }

      return null;
    } catch (e) {
      debugPrint('❌ Failed to get subscription info: $e');
      return null;
    }
  }

  /// Check if customer has any active entitlements
  bool _checkEntitlements(CustomerInfo customerInfo) {
    final clientActive = customerInfo.entitlements.active[RevenueCatConfig.clientEntitlement]?.isActive ?? false;
    final providerActive = customerInfo.entitlements.active[RevenueCatConfig.providerEntitlement]?.isActive ?? false;

    debugPrint('🔍 Entitlement check:');
    debugPrint('   Client active: $clientActive');
    debugPrint('   Provider active: $providerActive');

    return clientActive || providerActive;
  }
}
