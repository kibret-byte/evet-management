class PhoneValidationHelper {
  // Country-specific phone number validation rules
  static const Map<String, PhoneValidationRule> _validationRules = {
    'IT': PhoneValidationRule(minLength: 9, maxLength: 11, dialCode: '+39'),
    'CH': PhoneValidationRule(minLength: 9, maxLength: 9, dialCode: '+41'),
    'RO': PhoneValidationRule(minLength: 9, maxLength: 9, dialCode: '+40'),
    'GB': PhoneValidationRule(minLength: 10, maxLength: 11, dialCode: '+44'),
    'ES': PhoneValidationRule(minLength: 9, maxLength: 9, dialCode: '+34'),
    'PT': PhoneValidationRule(minLength: 9, maxLength: 9, dialCode: '+351'),
    'US': PhoneValidationRule(minLength: 10, maxLength: 10, dialCode: '+1'),
    'CA': PhoneValidationRule(minLength: 10, maxLength: 10, dialCode: '+1'),
    'DE': PhoneValidationRule(minLength: 10, maxLength: 12, dialCode: '+49'),
    'FR': PhoneValidationRule(minLength: 10, maxLength: 10, dialCode: '+33'),
    'AU': PhoneValidationRule(minLength: 8, maxLength: 9, dialCode: '+61'),
    'JP': PhoneValidationRule(minLength: 10, maxLength: 11, dialCode: '+81'),
    'CN': PhoneValidationRule(minLength: 11, maxLength: 11, dialCode: '+86'),
    'IN': PhoneValidationRule(minLength: 10, maxLength: 10, dialCode: '+91'),
    'BR': PhoneValidationRule(minLength: 10, maxLength: 11, dialCode: '+55'),
    'MX': PhoneValidationRule(minLength: 10, maxLength: 10, dialCode: '+52'),
    'RU': PhoneValidationRule(minLength: 10, maxLength: 10, dialCode: '+7'),
    'KR': PhoneValidationRule(minLength: 10, maxLength: 11, dialCode: '+82'),
    'TH': PhoneValidationRule(minLength: 9, maxLength: 9, dialCode: '+66'),
    'VN': PhoneValidationRule(minLength: 9, maxLength: 10, dialCode: '+84'),
    'PH': PhoneValidationRule(minLength: 10, maxLength: 10, dialCode: '+63'),
    'MY': PhoneValidationRule(minLength: 9, maxLength: 10, dialCode: '+60'),
    'SG': PhoneValidationRule(minLength: 8, maxLength: 8, dialCode: '+65'),
    'HK': PhoneValidationRule(minLength: 8, maxLength: 8, dialCode: '+852'),
    'TW': PhoneValidationRule(minLength: 9, maxLength: 9, dialCode: '+886'),
    'NZ': PhoneValidationRule(minLength: 8, maxLength: 9, dialCode: '+64'),
    'ZA': PhoneValidationRule(minLength: 9, maxLength: 9, dialCode: '+27'),
    'EG': PhoneValidationRule(minLength: 10, maxLength: 11, dialCode: '+20'),
    'NG': PhoneValidationRule(minLength: 10, maxLength: 11, dialCode: '+234'),
    'KE': PhoneValidationRule(minLength: 9, maxLength: 9, dialCode: '+254'),
    'GH': PhoneValidationRule(minLength: 9, maxLength: 9, dialCode: '+233'),
    'AR': PhoneValidationRule(minLength: 10, maxLength: 11, dialCode: '+54'),
    'CL': PhoneValidationRule(minLength: 8, maxLength: 9, dialCode: '+56'),
    'CO': PhoneValidationRule(minLength: 10, maxLength: 10, dialCode: '+57'),
    'PE': PhoneValidationRule(minLength: 9, maxLength: 9, dialCode: '+51'),
    'VE': PhoneValidationRule(minLength: 10, maxLength: 11, dialCode: '+58'),
  };

  /// Validates a phone number based on the country code
  static bool isValidPhoneNumber(String number, String countryCode) {
    // Remove any spaces, dashes, or other formatting
    final cleanNumber = number.replaceAll(RegExp(r'[^\d]'), '');

    // Global validation: phone number must be between 9-13 digits
    if (cleanNumber.length < 9 || cleanNumber.length > 13) {
      return false;
    }

    // Get validation rule for the country
    final rule = _validationRules[countryCode.toUpperCase()];

    if (rule != null) {
      return cleanNumber.length >= rule.minLength &&
          cleanNumber.length <= rule.maxLength;
    }

    // For countries not in our list, just check the global 9-13 rule
    return true;
  }

  /// Gets the validation rule for a specific country
  static PhoneValidationRule? getValidationRule(String countryCode) {
    return _validationRules[countryCode.toUpperCase()];
  }

  /// Gets a user-friendly validation message for a country
  static String getValidationMessage(String countryCode) {
    final rule = _validationRules[countryCode.toUpperCase()];
    if (rule != null) {
      if (rule.minLength == rule.maxLength) {
        return 'Please enter a valid ${rule.minLength}-digit phone number for ${countryCode.toUpperCase()}';
      } else {
        return 'Please enter a valid ${rule.minLength}-${rule.maxLength} digit phone number for ${countryCode.toUpperCase()}';
      }
    }
    return 'Please enter a valid phone number (9-13 digits)';
  }

  /// Formats a phone number with the country dial code
  static String formatPhoneNumber(String number, String countryCode) {
    final rule = _validationRules[countryCode.toUpperCase()];
    if (rule != null) {
      return '${rule.dialCode}$number';
    }
    return number;
  }
}

class PhoneValidationRule {
  final int minLength;
  final int maxLength;
  final String dialCode;

  const PhoneValidationRule({
    required this.minLength,
    required this.maxLength,
    required this.dialCode,
  });
}
