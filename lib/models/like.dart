import 'package:cloud_firestore/cloud_firestore.dart';

class Like {
  final String id;
  final String userId;
  final String postId;
  final DateTime likedAt;

  Like({
    required this.id,
    required this.userId,
    required this.postId,
    required this.likedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'postId': postId,
      'likedAt': Timestamp.fromDate(likedAt),
    };
  }

  factory Like.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Like(
      id: doc.id,
      userId: data['userId'] ?? '',
      postId: data['postId'] ?? '',
      likedAt: (data['likedAt'] as Timestamp).toDate(),
    );
  }
}
