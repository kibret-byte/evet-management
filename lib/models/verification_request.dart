import 'package:cloud_firestore/cloud_firestore.dart';

enum VerificationStatus {
  pending,
  approved,
  rejected,
}

class VerificationRequest {
  final String id;
  final String userId;
  final String userName;
  final String userEmail;
  final List<String> documentUrls;
  final String? notes;
  final VerificationStatus status;
  final String? reviewedBy;
  final String? rejectionReason;
  final DateTime createdAt;
  final DateTime? updatedAt;

  VerificationRequest({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.documentUrls,
    this.notes,
    required this.status,
    this.reviewedBy,
    this.rejectionReason,
    required this.createdAt,
    this.updatedAt,
  });

  factory VerificationRequest.fromMap(Map<String, dynamic> data, [String? documentId]) {
    return VerificationRequest(
      id: documentId ?? data['id'] ?? '',
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? '',
      userEmail: data['userEmail'] ?? '',
      documentUrls: List<String>.from(data['documentUrls'] ?? []),
      notes: data['notes'],
      status: VerificationStatus.values.firstWhere(
            (e) => e.toString().split('.').last == data['status'],
        orElse: () => VerificationStatus.pending,
      ),
      reviewedBy: data['reviewedBy'],
      rejectionReason: data['rejectionReason'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'userEmail': userEmail,
      'documentUrls': documentUrls,
      'notes': notes,
      'status': status.toString().split('.').last,
      'reviewedBy': reviewedBy,
      'rejectionReason': rejectionReason,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }
}
