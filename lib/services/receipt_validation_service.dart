import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../config/receipt_validation_config.dart';

class ReceiptValidationResult {
  final bool isValid;
  final int errorCode;
  final String errorMessage;
  final ReceiptInfo? receiptInfo;

  ReceiptValidationResult({
    required this.isValid,
    required this.errorCode,
    required this.errorMessage,
    this.receiptInfo,
  });
}

class ReceiptInfo {
  final String bundleId;
  final String applicationVersion;
  final String originalApplicationVersion;
  final List<InAppPurchase> inAppPurchases;

  ReceiptInfo({
    required this.bundleId,
    required this.applicationVersion,
    required this.originalApplicationVersion,
    required this.inAppPurchases,
  });
}

class InAppPurchase {
  final String productId;
  final String transactionId;
  final String originalTransactionId;
  final DateTime purchaseDate;
  final DateTime? originalPurchaseDate;
  final DateTime? expiresDate;
  final bool isTrialPeriod;
  final bool isInIntroOfferPeriod;

  InAppPurchase({
    required this.productId,
    required this.transactionId,
    required this.originalTransactionId,
    required this.purchaseDate,
    this.originalPurchaseDate,
    this.expiresDate,
    required this.isTrialPeriod,
    required this.isInIntroOfferPeriod,
  });

  factory InAppPurchase.fromMap(Map<String, dynamic> data) {
    return InAppPurchase(
      productId: data['product_id'] as String? ?? '',
      transactionId: data['transaction_id'] as String? ?? '',
      originalTransactionId: data['original_transaction_id'] as String? ?? '',
      purchaseDate: DateTime.fromMillisecondsSinceEpoch(
        (data['purchase_date_ms'] as String?) != null 
          ? int.parse(data['purchase_date_ms'] as String)
          : DateTime.now().millisecondsSinceEpoch,
      ),
      originalPurchaseDate: data['original_purchase_date_ms'] != null
          ? DateTime.fromMillisecondsSinceEpoch(
              int.parse(data['original_purchase_date_ms'] as String),
            )
          : null,
      expiresDate: data['expires_date_ms'] != null
          ? DateTime.fromMillisecondsSinceEpoch(
              int.parse(data['expires_date_ms'] as String),
            )
          : null,
      isTrialPeriod: data['is_trial_period'] == 'true',
      isInIntroOfferPeriod: data['is_in_intro_offer_period'] == 'true',
    );
  }
}

class ReceiptValidationService {
  static const String _productionUrl = 'https://buy.itunes.apple.com/verifyReceipt';
  static const String _sandboxUrl = 'https://sandbox.itunes.apple.com/verifyReceipt';
  
  /// Validates receipt against Apple's servers
  /// Follows Apple's recommended approach: try production first, then sandbox if needed
  static Future<ReceiptValidationResult> validateReceipt(String receiptData) async {
    try {
      // Step 1: Always try production environment first
      final productionResult = await _validateAgainstEnvironment(receiptData, _productionUrl);
      
      // Step 2: If production succeeds, return the result
      if (productionResult.isValid) {
        debugPrint('✅ Receipt validated successfully against production environment');
        return productionResult;
      }
      
      // Step 3: If production fails with sandbox receipt error (21007), try sandbox
      if (productionResult.errorCode == 21007) {
        debugPrint('🔄 Production validation failed with sandbox receipt error, trying sandbox...');
        final sandboxResult = await _validateAgainstEnvironment(receiptData, _sandboxUrl);
        
        if (sandboxResult.isValid) {
          debugPrint('✅ Receipt validated successfully against sandbox environment');
        } else {
          debugPrint('❌ Receipt validation failed against sandbox environment: ${sandboxResult.errorMessage}');
        }
        
        return sandboxResult;
      }
      
      // Step 4: If it's not a sandbox receipt error, return the production result
      debugPrint('❌ Receipt validation failed against production environment: ${productionResult.errorMessage}');
      return productionResult;
    } catch (e) {
      debugPrint('❌ Receipt validation failed with exception: $e');
      return ReceiptValidationResult(
        isValid: false,
        errorCode: -1,
        errorMessage: 'Receipt validation failed: $e',
      );
    }
  }
  
  /// Validates receipt against a specific environment (production or sandbox)
  static Future<ReceiptValidationResult> _validateAgainstEnvironment(
    String receiptData, 
    String validationUrl
  ) async {
    try {
      // Prepare the request payload according to Apple's specification
      final requestBody = {
        'receipt-data': receiptData,
        'password': ReceiptValidationConfig.appSharedSecret,
        'exclude-old-transactions': true,
      };
      
      debugPrint('🔍 Validating receipt against: $validationUrl');
      
      final response = await http.post(
        Uri.parse(validationUrl),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(requestBody),
      ).timeout(
        Duration(seconds: ReceiptValidationConfig.validationTimeoutSeconds),
      );
      
      if (response.statusCode != 200) {
        debugPrint('❌ HTTP error: ${response.statusCode}');
        return ReceiptValidationResult(
          isValid: false,
          errorCode: response.statusCode,
          errorMessage: 'HTTP error: ${response.statusCode}',
        );
      }
      
      final responseData = jsonDecode(response.body) as Map<String, dynamic>;
      final status = responseData['status'] as int;
      
      debugPrint('📊 Apple response status: $status');
      
      switch (status) {
        case 0:
          // Valid receipt - parse the receipt information
          final receipt = responseData['receipt'] as Map<String, dynamic>?;
          final inApp = receipt?['in_app'] as List<dynamic>? ?? [];
          
          debugPrint('✅ Receipt is valid with ${inApp.length} in-app purchases');
          
          return ReceiptValidationResult(
            isValid: true,
            errorCode: 0,
            errorMessage: 'Receipt is valid',
            receiptInfo: ReceiptInfo(
              bundleId: receipt?['bundle_id'] as String? ?? '',
              applicationVersion: receipt?['application_version'] as String? ?? '',
              originalApplicationVersion: receipt?['original_application_version'] as String? ?? '',
              inAppPurchases: inApp.map((purchase) => 
                InAppPurchase.fromMap(purchase as Map<String, dynamic>)
              ).toList(),
            ),
          );
          
        case 21007:
          // Sandbox receipt sent to production - this is expected behavior
          debugPrint('🔄 Sandbox receipt used in production environment (status 21007)');
          return ReceiptValidationResult(
            isValid: false,
            errorCode: 21007,
            errorMessage: 'Sandbox receipt used in production environment',
          );
          
        case 21008:
          // Production receipt sent to sandbox - this should not happen in normal flow
          debugPrint('❌ Production receipt used in sandbox environment (status 21008)');
          return ReceiptValidationResult(
            isValid: false,
            errorCode: 21008,
            errorMessage: 'Production receipt used in sandbox environment',
          );
          
        default:
          // Handle all other error codes
          final errorMessage = _getErrorMessage(status);
          debugPrint('❌ Receipt validation failed with status $status: $errorMessage');
          return ReceiptValidationResult(
            isValid: false,
            errorCode: status,
            errorMessage: errorMessage,
          );
      }
    } catch (e) {
      debugPrint('❌ Error validating receipt against $validationUrl: $e');
      return ReceiptValidationResult(
        isValid: false,
        errorCode: -1,
        errorMessage: 'Network error: $e',
      );
    }
  }
  
  /// Get user-friendly error message for status code
  static String _getErrorMessage(int status) {
    switch (status) {
      case 21000:
        return 'The App Store could not read the JSON object you provided.';
      case 21002:
        return 'The data in the receipt-data property was malformed.';
      case 21003:
        return 'The receipt could not be authenticated.';
      case 21004:
        return 'The shared secret you provided does not match the shared secret on file for your account.';
      case 21005:
        return 'The receipt server is not currently available.';
      case 21006:
        return 'This receipt is valid but the subscription has expired.';
      case 21007:
        return 'This receipt is from the test environment, but it was sent to the production environment for verification.';
      case 21008:
        return 'This receipt is from the production environment, but it was sent to the test environment for verification.';
      case 21010:
        return 'This receipt could not be authorized.';
      case 21011:
        return 'Internal data access error.';
      case 21099:
        return 'Unknown error occurred.';
      default:
        return 'Unknown error occurred (Status: $status).';
    }
  }
}
