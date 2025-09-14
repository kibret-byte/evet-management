import 'package:cloud_firestore/cloud_firestore.dart';
import 'user_role.dart';

enum SubscriptionStatus { active, expired, cancelled, pending, trial }

class SubscriptionStatusModel {
  final String id;
  final String userId;
  final String productId;
  final String offeringId;
  final UserRole userRole;
  final SubscriptionStatus status;
  final DateTime startDate;
  final DateTime? endDate;
  final DateTime? expirationDate;
  final DateTime? trialEndDate;
  final bool isTrial;
  final bool autoRenew;
  final String? transactionId;
  final String? receiptData;
  final DateTime createdAt;
  final DateTime updatedAt;

  const SubscriptionStatusModel({
    required this.id,
    required this.userId,
    required this.productId,
    required this.offeringId,
    required this.userRole,
    required this.status,
    required this.startDate,
    this.endDate,
    this.expirationDate,
    this.trialEndDate,
    this.isTrial = false,
    this.autoRenew = true,
    this.transactionId,
    this.receiptData,
    required this.createdAt,
    required this.updatedAt,
  });

  factory SubscriptionStatusModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return SubscriptionStatusModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      productId: data['productId'] ?? '',
      offeringId: data['offeringId'] ?? '',
      userRole: UserRoleExtension.fromString(data['userRole']),
      status: _subscriptionStatusFromString(data['status']),
      startDate: (data['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endDate: (data['endDate'] as Timestamp?)?.toDate(),
      expirationDate: (data['expirationDate'] as Timestamp?)?.toDate(),
      trialEndDate: (data['trialEndDate'] as Timestamp?)?.toDate(),
      isTrial: data['isTrial'] ?? false,
      autoRenew: data['autoRenew'] ?? true,
      transactionId: data['transactionId'],
      receiptData: data['receiptData'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'productId': productId,
      'offeringId': offeringId,
      'userRole': userRole.value,
      'status': status.value,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': endDate != null ? Timestamp.fromDate(endDate!) : null,
      'expirationDate': expirationDate != null ? Timestamp.fromDate(expirationDate!) : null,
      'trialEndDate': trialEndDate != null ? Timestamp.fromDate(trialEndDate!) : null,
      'isTrial': isTrial,
      'autoRenew': autoRenew,
      'transactionId': transactionId,
      'receiptData': receiptData,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory SubscriptionStatusModel.create({
    required String userId,
    required String productId,
    required String offeringId,
    required UserRole userRole,
    required DateTime startDate,
    DateTime? endDate,
    DateTime? expirationDate,
    DateTime? trialEndDate,
    bool isTrial = false,
    bool autoRenew = true,
    String? transactionId,
    String? receiptData,
  }) {
    final now = DateTime.now();
    return SubscriptionStatusModel(
      id: '',
      userId: userId,
      productId: productId,
      offeringId: offeringId,
      userRole: userRole,
      status: SubscriptionStatus.active,
      startDate: startDate,
      endDate: endDate,
      expirationDate: expirationDate,
      trialEndDate: trialEndDate,
      isTrial: isTrial,
      autoRenew: autoRenew,
      transactionId: transactionId,
      receiptData: receiptData,
      createdAt: now,
      updatedAt: now,
    );
  }

  // Getters
  bool get isActive => status == SubscriptionStatus.active;
  bool get isExpired => status == SubscriptionStatus.expired || _isExpiredByDate();
  bool get isCancelled => status == SubscriptionStatus.cancelled;
  bool get isPending => status == SubscriptionStatus.pending;
  bool get isInTrial => isTrial && trialEndDate != null && trialEndDate!.isAfter(DateTime.now());

  // Check if subscription is expired by date
  bool _isExpiredByDate() {
    if (expirationDate != null) {
      return DateTime.now().isAfter(expirationDate!);
    }
    if (endDate != null) {
      return DateTime.now().isAfter(endDate!);
    }
    return false;
  }

  // Get days remaining until expiration
  int? get daysUntilExpiration {
    if (expirationDate != null) {
      final difference = expirationDate!.difference(DateTime.now()).inDays;
      return difference > 0 ? difference : 0;
    }
    if (endDate != null) {
      final difference = endDate!.difference(DateTime.now()).inDays;
      return difference > 0 ? difference : 0;
    }
    return null;
  }

  // Get days remaining in trial
  int? get daysRemainingInTrial {
    if (isTrial && trialEndDate != null) {
      final difference = trialEndDate!.difference(DateTime.now()).inDays;
      return difference > 0 ? difference : 0;
    }
    return null;
  }

  // Check if subscription will expire soon (within 7 days)
  bool get willExpireSoon {
    final daysRemaining = daysUntilExpiration;
    return daysRemaining != null && daysRemaining <= 7;
  }

  // Copy with method
  SubscriptionStatusModel copyWith({
    String? id,
    String? userId,
    String? productId,
    String? offeringId,
    UserRole? userRole,
    SubscriptionStatus? status,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? expirationDate,
    DateTime? trialEndDate,
    bool? isTrial,
    bool? autoRenew,
    String? transactionId,
    String? receiptData,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SubscriptionStatusModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      productId: productId ?? this.productId,
      offeringId: offeringId ?? this.offeringId,
      userRole: userRole ?? this.userRole,
      status: status ?? this.status,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      expirationDate: expirationDate ?? this.expirationDate,
      trialEndDate: trialEndDate ?? this.trialEndDate,
      isTrial: isTrial ?? this.isTrial,
      autoRenew: autoRenew ?? this.autoRenew,
      transactionId: transactionId ?? this.transactionId,
      receiptData: receiptData ?? this.receiptData,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Update status based on current date
  SubscriptionStatusModel updateStatus() {
    SubscriptionStatus newStatus = status;
    
    if (isExpired && status != SubscriptionStatus.expired) {
      newStatus = SubscriptionStatus.expired;
    } else if (isInTrial && status != SubscriptionStatus.active) {
      newStatus = SubscriptionStatus.active;
    }
    
    if (newStatus != status) {
      return copyWith(
        status: newStatus,
        updatedAt: DateTime.now(),
      );
    }
    
    return this;
  }

  // Equality and toString
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SubscriptionStatusModel &&
        other.id == id &&
        other.userId == userId &&
        other.productId == productId &&
        other.offeringId == offeringId &&
        other.userRole == userRole &&
        other.status == status &&
        other.startDate == startDate &&
        other.endDate == endDate &&
        other.expirationDate == expirationDate &&
        other.trialEndDate == trialEndDate &&
        other.isTrial == isTrial &&
        other.autoRenew == autoRenew &&
        other.transactionId == transactionId &&
        other.receiptData == receiptData;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        userId.hashCode ^
        productId.hashCode ^
        offeringId.hashCode ^
        userRole.hashCode ^
        status.hashCode ^
        startDate.hashCode ^
        endDate.hashCode ^
        expirationDate.hashCode ^
        trialEndDate.hashCode ^
        isTrial.hashCode ^
        autoRenew.hashCode ^
        transactionId.hashCode ^
        receiptData.hashCode;
  }

  @override
  String toString() {
    return 'SubscriptionStatusModel(id: $id, userId: $userId, productId: $productId, status: $status, expirationDate: $expirationDate, isExpired: $isExpired)';
  }

  // Helper method to convert string to SubscriptionStatus
  static SubscriptionStatus _subscriptionStatusFromString(String? statusStr) {
    switch (statusStr?.toLowerCase()) {
      case 'active':
        return SubscriptionStatus.active;
      case 'expired':
        return SubscriptionStatus.expired;
      case 'cancelled':
        return SubscriptionStatus.cancelled;
      case 'pending':
        return SubscriptionStatus.pending;
      case 'trial':
        return SubscriptionStatus.trial;
      default:
        return SubscriptionStatus.pending;
    }
  }
}

// Extension for SubscriptionStatus enum
extension SubscriptionStatusExtension on SubscriptionStatus {
  String get value {
    return toString().split('.').last;
  }

  String get displayName {
    switch (this) {
      case SubscriptionStatus.active:
        return 'Active';
      case SubscriptionStatus.expired:
        return 'Expired';
      case SubscriptionStatus.cancelled:
        return 'Cancelled';
      case SubscriptionStatus.pending:
        return 'Pending';
      case SubscriptionStatus.trial:
        return 'Trial';
    }
  }
} 
