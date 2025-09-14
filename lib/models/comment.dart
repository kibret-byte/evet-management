import 'package:cloud_firestore/cloud_firestore.dart';

class Comment {
  final String id;
  final String userId;
  final String postId;
  final String? parentCommentId;
  final String content;
  final DateTime createdAt;
  final int replyCount;

  Comment({
    required this.id,
    required this.userId,
    required this.postId,
    this.parentCommentId,
    required this.content,
    required this.createdAt,
    this.replyCount = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'postId': postId,
      'parentCommentId': parentCommentId,
      'content': content,
      'createdAt': Timestamp.fromDate(createdAt),
      'replyCount': replyCount,
    };
  }

  factory Comment.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Comment(
      id: doc.id,
      userId: data['userId'] ?? '',
      postId: data['postId'] ?? '',
      parentCommentId: data['parentCommentId'],
      content: data['content'] ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      replyCount: data['replyCount'] ?? 0,
    );
  }
}
