// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:final_event/constants/app_constants.dart';
//
// enum SubscriptionTier { free, basic, premium, enterprise }
//
// class Subscription {
//   final String id;
//   final String userId;
//   final SubscriptionTier tier;
//   final DateTime startDate;
//   final DateTime? endDate;
//   final bool isActive;
//
//   // Feature lists
//   static const List<String> freeFeatures = AppConstants.freeFeatures;
//   static const List<String> basicFeatures = AppConstants.basicFeatures;
//   static const List<String> premiumFeatures = AppConstants.premiumFeatures;
//
//   Subscription({
//     required this.id,
//     required this.userId,
//     required this.tier,
//     required this.startDate,
//     this.endDate,
//     required this.isActive,
//   });
//
//   factory Subscription.fromFirestore(DocumentSnapshot doc) {
//     final data = doc.data() as Map<String, dynamic>;
//     return Subscription(
//       id: doc.id,
//       userId: data['userId'] ?? '',
//       tier: _subscriptionTierFromString(data['tier']),
//       startDate: (data['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
//       endDate: (data['endDate'] as Timestamp?)?.toDate(),
//       isActive: data['isActive'] ?? false,
//     );
//   }
//
//   Map<String, dynamic> toMap() {
//     return {
//       'userId': userId,
//       'tier': tier.toString().split('.').last,
//       'startDate': Timestamp.fromDate(startDate),
//       'endDate': endDate != null ? Timestamp.fromDate(endDate!) : null,
//       'isActive': isActive,
//     };
//   }
//
//   bool hasFeature(String feature) {
//     switch (tier) {
//       case SubscriptionTier.free:
//         return freeFeatures.contains(feature);
//       case SubscriptionTier.basic:
//         return basicFeatures.contains(feature);
//       case SubscriptionTier.premium:
//         return premiumFeatures.contains(feature);
//       case SubscriptionTier.enterprise:
//         return true; // Enterprise has all features
//     }
//   }
//
//   static SubscriptionTier _subscriptionTierFromString(String? tierStr) {
//     if (tierStr == null) return SubscriptionTier.free;
//
//     switch (tierStr.toLowerCase()) {
//       case 'basic':
//         return SubscriptionTier.basic;
//       case 'premium':
//         return SubscriptionTier.premium;
//       case 'enterprise':
//         return SubscriptionTier.enterprise;
//       default:
//         return SubscriptionTier.free;
//     }
//   }
// }
import 'package:cloud_firestore/cloud_firestore.dart';

enum SubscriptionTier {
  free,
  basic,
  premium,
  enterprise
}

class Subscription {
  final String id;
  final String userId;
  final String subscriptionStatus; // 'trial', 'active', 'cancelled', 'expired'
  final DateTime? trialStartDate;
  final DateTime? trialEndDate;
  final String plan;
  final Map<String, dynamic> features;
  final String? paymentMethod;
  final DateTime? lastPaymentDate;
  final DateTime? nextBillingDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  Subscription({
    required this.id,
    required this.userId,
    required this.subscriptionStatus,
    this.trialStartDate,
    this.trialEndDate,
    required this.plan,
    required this.features,
    this.paymentMethod,
    this.lastPaymentDate,
    this.nextBillingDate,
    required this.createdAt,
    required this.updatedAt,
  });

  // Check if subscription is active
  bool get isActive => subscriptionStatus == 'active';

  // Check if trial is active
  bool get isTrialActive {
    if (subscriptionStatus != 'trial' || trialEndDate == null) {
      return false;
    }
    return DateTime.now().isBefore(trialEndDate!);
  }

  // Check if user has a specific feature
  bool hasFeature(String feature) {
    if (isActive) {
      return features.containsKey(feature) && features[feature] == true;
    }

    if (isTrialActive) {
      // Check trial features
      if (feature == 'createEvent') {
        return (features['eventsCreated'] ?? 0) < (features['maxEvents'] ?? 3);
      } else if (feature == 'sendMessage') {
        return (features['messagesSent'] ?? 0) < (features['maxMessages'] ?? 5);
      } else if (feature == 'contactArtist') {
        return (features['artistsContacted'] ?? 0) < (features['maxArtistsContacted'] ?? 3);
      }
    }

    return false;
  }

  // Get days remaining in trial
  int get trialDaysRemaining {
    if (!isTrialActive || trialEndDate == null) {
      return 0;
    }

    final now = DateTime.now();
    return trialEndDate!.difference(now).inDays;
  }

  // Returns the number of days since the last payment or start date
  int get daysSinceLastPayment {
    final referenceDate = lastPaymentDate ?? createdAt;
    return DateTime.now().difference(referenceDate).inDays;
  }

  // Returns true if the subscription is expired (over 30 days since last payment or after nextBillingDate)
  bool get isExpired {
    if (subscriptionStatus == 'expired' || subscriptionStatus == 'cancelled') return true;
    if (nextBillingDate != null) return DateTime.now().isAfter(nextBillingDate!);
    return daysSinceLastPayment > 30;
  }

  // Returns days remaining until expiration (for monthly)
  int get daysRemaining {
    if (nextBillingDate != null) {
      return nextBillingDate!.difference(DateTime.now()).inDays;
    }
    return 30 - daysSinceLastPayment;
  }

  // Factory method to create Subscription from Firestore document
  factory Subscription.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return Subscription(
      id: doc.id,
      userId: data['userId'] ?? '',
      subscriptionStatus: data['subscriptionStatus'] ?? 'free',
      trialStartDate: data['trialStartDate'] != null
          ? (data['trialStartDate'] as Timestamp).toDate()
          : null,
      trialEndDate: data['trialEndDate'] != null
          ? (data['trialEndDate'] as Timestamp).toDate()
          : null,
      plan: data['plan'] ?? 'free',
      features: data['features'] ?? {},
      paymentMethod: data['paymentMethod'],
      lastPaymentDate: data['lastPaymentDate'] != null
          ? (data['lastPaymentDate'] as Timestamp).toDate()
          : null,
      nextBillingDate: data['nextBillingDate'] != null
          ? (data['nextBillingDate'] as Timestamp).toDate()
          : null,
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  // Convert Subscription to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'subscriptionStatus': subscriptionStatus,
      'trialStartDate': trialStartDate != null ? Timestamp.fromDate(trialStartDate!) : null,
      'trialEndDate': trialEndDate != null ? Timestamp.fromDate(trialEndDate!) : null,
      'plan': plan,
      'features': features,
      'paymentMethod': paymentMethod,
      'lastPaymentDate': lastPaymentDate != null ? Timestamp.fromDate(lastPaymentDate!) : null,
      'nextBillingDate': nextBillingDate != null ? Timestamp.fromDate(nextBillingDate!) : null,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt) : FieldValue.serverTimestamp(),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt) : FieldValue.serverTimestamp(),
    };
  }
}
