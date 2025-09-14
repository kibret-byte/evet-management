import 'package:cloud_firestore/cloud_firestore.dart';

enum SuspensionType { temporary, permanent }
enum SuspensionStatus { active, expired, lifted }

class UserSuspension {
  final String id;
  final String userId;
  final String moderatorId;
  final SuspensionType type;
  final SuspensionStatus status;
  final DateTime suspendedAt;
  final DateTime? suspendedUntil;
  final String reason;
  final String? moderatorNotes;
  final String? reportId;

  UserSuspension({
    required this.id,
    required this.userId,
    required this.moderatorId,
    required this.type,
    required this.status,
    required this.suspendedAt,
    this.suspendedUntil,
    required this.reason,
    this.moderatorNotes,
    this.reportId,
  });

  factory UserSuspension.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserSuspension.fromMap(doc.id, data);
  }

  factory UserSuspension.fromMap(String id, Map<String, dynamic> data) {
    return UserSuspension(
      id: id,
      userId: data['userId'] ?? '',
      moderatorId: data['moderatorId'] ?? '',
      type: _suspensionTypeFromString(data['type']),
      status: _suspensionStatusFromString(data['status']),
      suspendedAt: (data['suspendedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      suspendedUntil: (data['suspendedUntil'] as Timestamp?)?.toDate(),
      reason: data['reason'] ?? '',
      moderatorNotes: data['moderatorNotes'],
      reportId: data['reportId'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'moderatorId': moderatorId,
      'type': type.toString(),
      'status': status.toString(),
      'suspendedAt': Timestamp.fromDate(suspendedAt),
      'suspendedUntil': suspendedUntil != null ? Timestamp.fromDate(suspendedUntil!) : null,
      'reason': reason,
      'moderatorNotes': moderatorNotes,
      'reportId': reportId,
    };
  }

  bool get isActive {
    if (status == SuspensionStatus.lifted) return false;
    if (type == SuspensionType.permanent) return status == SuspensionStatus.active;
    if (suspendedUntil != null) {
      return DateTime.now().isBefore(suspendedUntil!);
    }
    return status == SuspensionStatus.active;
  }

  bool get isExpired {
    if (type == SuspensionType.permanent) return false;
    if (suspendedUntil == null) return false;
    return DateTime.now().isAfter(suspendedUntil!);
  }

  Duration? get remainingTime {
    if (type == SuspensionType.permanent || suspendedUntil == null) return null;
    final now = DateTime.now();
    if (now.isAfter(suspendedUntil!)) return Duration.zero;
    return suspendedUntil!.difference(now);
  }

  static SuspensionType _suspensionTypeFromString(String? typeStr) {
    if (typeStr == null) return SuspensionType.temporary;
    switch (typeStr) {
      case 'SuspensionType.temporary':
        return SuspensionType.temporary;
      case 'SuspensionType.permanent':
        return SuspensionType.permanent;
      default:
        return SuspensionType.temporary;
    }
  }

  static SuspensionStatus _suspensionStatusFromString(String? statusStr) {
    if (statusStr == null) return SuspensionStatus.active;
    switch (statusStr) {
      case 'SuspensionStatus.active':
        return SuspensionStatus.active;
      case 'SuspensionStatus.expired':
        return SuspensionStatus.expired;
      case 'SuspensionStatus.lifted':
        return SuspensionStatus.lifted;
      default:
        return SuspensionStatus.active;
    }
  }
} 