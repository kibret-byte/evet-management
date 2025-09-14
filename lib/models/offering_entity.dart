import 'package:purchases_flutter/purchases_flutter.dart';
import 'user_role.dart';

class OfferingEntity {
  final String identifier;
  final String description;
  final String priceWithCurrency;
  final String? productId;
  final bool isLifetime;
  final bool isMonthly;
  final bool isAnnual;
  final UserRole targetRole;
  final double price;
  final String currency;

  const OfferingEntity({
    required this.identifier,
    required this.description,
    required this.priceWithCurrency,
    this.productId,
    this.isLifetime = false,
    this.isMonthly = false,
    this.isAnnual = false,
    required this.targetRole,
    required this.price,
    required this.currency,
  });

  // Add packageType getter
  String get packageType {
    if (isLifetime) return 'lifetime';
    if (isMonthly) return 'monthly';
    if (isAnnual) return 'annual';
    return 'monthly'; // default
  }

  factory OfferingEntity.fromRevenueCatOffering(Offering offering, String packageType, UserRole role) {
    Package? package;
    bool isLifetime = false;
    bool isMonthly = false;
    bool isAnnual = false;

    switch (packageType) {
      case 'lifetime':
        package = offering.lifetime;
        isLifetime = true;
        break;
      case 'monthly':
        package = offering.monthly;
        isMonthly = true;
        break;
      case 'annual':
        package = offering.annual;
        isAnnual = true;
        break;
      default:
        package = offering.monthly; // fallback
        isMonthly = true;
    }

    if (package == null) return OfferingEntity.empty();

    // Extract price and currency from priceString
    final priceString = package.storeProduct.priceString;
    final priceInfo = _parsePriceString(priceString);
    
    return OfferingEntity(
      identifier: offering.identifier,
      description: package.storeProduct.description,
      priceWithCurrency: priceString,
      productId: package.storeProduct.identifier,
      isLifetime: isLifetime,
      isMonthly: isMonthly,
      isAnnual: isAnnual,
      targetRole: role,
      price: priceInfo['price'] ?? 0.0,
      currency: priceInfo['currency'] ?? 'EUR',
    );
  }

  factory OfferingEntity.empty() {
    return const OfferingEntity(
      identifier: '',
      description: '',
      priceWithCurrency: '',
      productId: null,
      isLifetime: false,
      isMonthly: false,
      isAnnual: false,
      targetRole: UserRole.client,
      price: 0.0,
      currency: 'EUR',
    );
  }

  // Create role-based offerings
  factory OfferingEntity.createRoleBasedOffering({
    required String packageType,
    required UserRole role,
    required String productId,
    required String description,
  }) {
    final isLifetime = packageType == 'lifetime';
    final isMonthly = packageType == 'monthly';
    final isAnnual = packageType == 'annual';
    
    // Set pricing based on role
    double price;
    String currency = 'EUR';
    
    if (role == UserRole.client) {
      price = 5.0; // €5/month for users/clients
    } else if (role == UserRole.serviceProvider) {
      price = 8.99; // €8.99/month for artists and organizers
    } else {
      price = 0.0; // Free for admins
    }
    
    // Adjust price for different periods
    if (isAnnual) {
      price = price * 12 * 0.8; // 20% discount for annual
    } else if (isLifetime) {
      price = price * 12 * 2; // 2 years worth for lifetime
    }
    
    final priceString = '€${price.toStringAsFixed(2)}';
    
    return OfferingEntity(
      identifier: '${role.value}_$packageType',
      description: description,
      priceWithCurrency: priceString,
      productId: productId,
      isLifetime: isLifetime,
      isMonthly: isMonthly,
      isAnnual: isAnnual,
      targetRole: role,
      price: price,
      currency: currency,
    );
  }

  // Parse price string to extract price and currency
  static Map<String, dynamic> _parsePriceString(String priceString) {
    try {
      // Remove currency symbols and extract price
      final cleanPrice = priceString.replaceAll(RegExp(r'[^\d.,]'), '');
      final price = double.tryParse(cleanPrice.replaceAll(',', '.')) ?? 0.0;
      
      // Extract currency (assuming EUR for now)
      String currency = 'EUR';
      if (priceString.contains('€')) {
        currency = 'EUR';
      } else if (priceString.contains('\$')) {
        currency = 'USD';
      }
      
      return {
        'price': price,
        'currency': currency,
      };
    } catch (e) {
      return {
        'price': 0.0,
        'currency': 'EUR',
      };
    }
  }

  // Convert to Map for storage/transmission
  Map<String, dynamic> toMap() {
    return {
      'identifier': identifier,
      'description': description,
      'priceWithCurrency': priceWithCurrency,
      'productId': productId,
      'isLifetime': isLifetime,
      'isMonthly': isMonthly,
      'isAnnual': isAnnual,
      'targetRole': targetRole.value,
      'price': price,
      'currency': currency,
    };
  }

  // Create from Map
  factory OfferingEntity.fromMap(Map<String, dynamic> map) {
    return OfferingEntity(
      identifier: map['identifier'] ?? '',
      description: map['description'] ?? '',
      priceWithCurrency: map['priceWithCurrency'] ?? '',
      productId: map['productId'],
      isLifetime: map['isLifetime'] ?? false,
      isMonthly: map['isMonthly'] ?? false,
      isAnnual: map['isAnnual'] ?? false,
      targetRole: UserRoleExtension.fromString(map['targetRole']),
      price: (map['price'] ?? 0.0).toDouble(),
      currency: map['currency'] ?? 'EUR',
    );
  }

  // Copy with method for immutability
  OfferingEntity copyWith({
    String? identifier,
    String? description,
    String? priceWithCurrency,
    String? productId,
    bool? isLifetime,
    bool? isMonthly,
    bool? isAnnual,
    UserRole? targetRole,
    double? price,
    String? currency,
  }) {
    return OfferingEntity(
      identifier: identifier ?? this.identifier,
      description: description ?? this.description,
      priceWithCurrency: priceWithCurrency ?? this.priceWithCurrency,
      productId: productId ?? this.productId,
      isLifetime: isLifetime ?? this.isLifetime,
      isMonthly: isMonthly ?? this.isMonthly,
      isAnnual: isAnnual ?? this.isAnnual,
      targetRole: targetRole ?? this.targetRole,
      price: price ?? this.price,
      currency: currency ?? this.currency,
    );
  }

  // Getters
  bool get isEmpty => identifier.isEmpty;
  bool get isNotEmpty => !isEmpty;
  
  // Check if offering is suitable for a specific role
  bool isSuitableForRole(UserRole role) {
    return targetRole == role || targetRole == UserRole.client;
  }

  // Get display name for the offering
  String get displayName {
    final roleName = targetRole.displayName;
    if (isLifetime) return 'Lifetime $roleName Plan';
    if (isAnnual) return 'Annual $roleName Plan';
    if (isMonthly) return 'Monthly $roleName Plan';
    return '$roleName Plan';
  }

  // Equality and toString
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OfferingEntity &&
        other.identifier == identifier &&
        other.description == description &&
        other.priceWithCurrency == priceWithCurrency &&
        other.productId == productId &&
        other.isLifetime == isLifetime &&
        other.isMonthly == isMonthly &&
        other.isAnnual == isAnnual &&
        other.targetRole == targetRole &&
        other.price == price &&
        other.currency == currency;
  }

  @override
  int get hashCode {
    return identifier.hashCode ^
        description.hashCode ^
        priceWithCurrency.hashCode ^
        productId.hashCode ^
        isLifetime.hashCode ^
        isMonthly.hashCode ^
        isAnnual.hashCode ^
        targetRole.hashCode ^
        price.hashCode ^
        currency.hashCode;
  }

  @override
  String toString() {
    return 'OfferingEntity(identifier: $identifier, description: $description, priceWithCurrency: $priceWithCurrency, productId: $productId, isLifetime: $isLifetime, isMonthly: $isMonthly, isAnnual: $isAnnual, targetRole: $targetRole, price: $price, currency: $currency)';
  }
} 
