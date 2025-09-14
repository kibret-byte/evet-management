class ReceiptValidationConfig {
  static const String appSharedSecret = 'df3c018bc5724581a3df88dc9b2a31c9';
  static const String bundleId = 'com.successino.app';
  static const bool enableReceiptValidation = true;
  static const bool enableValidationLogging = true;
  static const int validationTimeoutSeconds = 30;
  static const int maxRetryAttempts = 3;
  static const bool validateOnEveryPurchase = true;
  static const bool validateOnAppLaunch = false;
  static const String productionValidationUrl = 'https://buy.itunes.apple.com/verifyReceipt';
  static const String sandboxValidationUrl = 'https://sandbox.itunes.apple.com/verifyReceipt';
}
