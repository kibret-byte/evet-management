import 'package:cloud_firestore/cloud_firestore.dart';

class BroadcastSummary {
  final String id;
  final String senderId;
  final String message;
  final List<String> recipientIds;
  final DateTime createdAt;
  final String type;

  BroadcastSummary({
    required this.id,
    required this.senderId,
    required this.message,
    required this.recipientIds,
    required this.createdAt,
    required this.type,
  });

  factory BroadcastSummary.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return BroadcastSummary(
      id: doc.id,
      senderId: data['senderId'] ?? '',
      message: data['message'] ?? '',
      recipientIds: List<String>.from(data['recipientIds'] ?? []),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      type: data['type'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'message': message,
      'recipientIds': recipientIds,
      'createdAt': Timestamp.fromDate(createdAt),
      'type': type,
    };
  }
}
