import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:final_event/models/like.dart';
import 'package:final_event/models/comment.dart';

class InteractionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Like an event
  Future<void> likeEvent(String eventId, String userId) async {
    final batch = _firestore.batch();

    // Create like document
    final likeRef = _firestore.collection('likes').doc();
    final like = Like(
      id: likeRef.id,
      userId: userId,
      postId: eventId,
      likedAt: DateTime.now(),
    );
    batch.set(likeRef, like.toMap());

    // Update event's like count
    final eventRef = _firestore.collection('events').doc(eventId);
    batch.update(eventRef, {'likeCount': FieldValue.increment(1)});

    await batch.commit();
  }

  // Unlike an event
  Future<void> unlikeEvent(String eventId, String userId) async {
    final batch = _firestore.batch();

    // Delete like document
    final likeQuery =
    await _firestore
        .collection('likes')
        .where('postId', isEqualTo: eventId)
        .where('userId', isEqualTo: userId)
        .get();

    if (likeQuery.docs.isNotEmpty) {
      batch.delete(likeQuery.docs.first.reference);
    }

    // Update event's like count
    final eventRef = _firestore.collection('events').doc(eventId);
    batch.update(eventRef, {'likeCount': FieldValue.increment(-1)});

    await batch.commit();
  }

  // Check if user has liked an event
  Future<bool> hasLikedEvent(String eventId, String userId) async {
    final query =
    await _firestore
        .collection('likes')
        .where('postId', isEqualTo: eventId)
        .where('userId', isEqualTo: userId)
        .get();
    return query.docs.isNotEmpty;
  }

  // Add a comment
  Future<void> addComment(
      String eventId,
      String userId,
      String content, {
        String? parentCommentId,
      }) async {
    final batch = _firestore.batch();

    // Create comment document
    final commentRef = _firestore.collection('comments').doc();
    final comment = Comment(
      id: commentRef.id,
      userId: userId,
      postId: eventId,
      parentCommentId: parentCommentId,
      content: content,
      createdAt: DateTime.now(),
    );
    batch.set(commentRef, comment.toMap());

    // Update event's comment count
    final eventRef = _firestore.collection('events').doc(eventId);
    batch.update(eventRef, {'commentCount': FieldValue.increment(1)});

    // If this is a reply, update parent comment's reply count
    if (parentCommentId != null) {
      final parentCommentRef = _firestore
          .collection('comments')
          .doc(parentCommentId);
      batch.update(parentCommentRef, {'replyCount': FieldValue.increment(1)});
    }

    await batch.commit();
  }

  // Update a comment
  Future<void> updateComment(String commentId, String newContent) async {
    await _firestore.collection('comments').doc(commentId).update({
      'content': newContent,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Delete a comment
  Future<void> deleteComment(String commentId, String eventId) async {
    final batch = _firestore.batch();

    // Get the comment to check if it has replies
    final commentDoc = await _firestore.collection('comments').doc(commentId).get();
    final commentData = commentDoc.data();

    if (commentData != null) {
      // Delete all replies first
      final repliesQuery = await _firestore
          .collection('comments')
          .where('parentCommentId', isEqualTo: commentId)
          .get();

      for (final replyDoc in repliesQuery.docs) {
        batch.delete(replyDoc.reference);
      }

      // Delete the comment itself
      batch.delete(commentDoc.reference);

      // Update event's comment count (including replies)
      final totalCommentsToDelete = repliesQuery.docs.length + 1;
      final eventRef = _firestore.collection('events').doc(eventId);
      batch.update(eventRef, {'commentCount': FieldValue.increment(-totalCommentsToDelete)});

      // If this is a reply, update parent comment's reply count
      if (commentData['parentCommentId'] != null) {
        final parentCommentRef = _firestore
            .collection('comments')
            .doc(commentData['parentCommentId']);
        batch.update(parentCommentRef, {'replyCount': FieldValue.increment(-1)});
      }
    }

    await batch.commit();
  }

  // Get event comments
  Stream<List<Comment>> getPostComments(String eventId) {
    return _firestore
        .collection('comments')
        .where('postId', isEqualTo: eventId)
        .where('parentCommentId', isNull: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
          snapshot.docs.map((doc) => Comment.fromFirestore(doc)).toList(),
    );
  }

  // Get comment replies
  Stream<List<Comment>> getCommentReplies(String commentId) {
    return _firestore
        .collection('comments')
        .where('parentCommentId', isEqualTo: commentId)
        .orderBy('createdAt', descending: false) // Replies in chronological order
        .snapshots()
        .map(
          (snapshot) =>
          snapshot.docs.map((doc) => Comment.fromFirestore(doc)).toList(),
    );
  }

  // Get like count for an event
  Stream<int> getLikeCount(String eventId) {
    return _firestore
        .collection('events')
        .doc(eventId)
        .snapshots()
        .map((doc) => doc.data()?['likeCount'] as int? ?? 0);
  }

  Future<int> getLikeCountOnce(String eventId) async {
    final doc = await _firestore.collection('events').doc(eventId).get();
    return doc.data()?['likeCount'] as int? ?? 0;
  }

  // Get comment count for an event
  Stream<int> getCommentCount(String eventId) {
    return _firestore
        .collection('events')
        .doc(eventId)
        .snapshots()
        .map((doc) => doc.data()?['commentCount'] as int? ?? 0);
  }

  // Like a comment
  Future<void> likeComment(String commentId, String userId) async {
    final likeRef = _firestore.collection('comments').doc(commentId).collection('likes').doc(userId);
    await likeRef.set({'likedAt': FieldValue.serverTimestamp()});
  }

  // Unlike a comment
  Future<void> unlikeComment(String commentId, String userId) async {
    final likeRef = _firestore.collection('comments').doc(commentId).collection('likes').doc(userId);
    await likeRef.delete();
  }

  // Check if user has liked a comment
  Future<bool> hasLikedComment(String commentId, String userId) async {
    final likeDoc = await _firestore.collection('comments').doc(commentId).collection('likes').doc(userId).get();
    return likeDoc.exists;
  }

  // Get like count for a comment (real-time)
  Stream<int> getCommentLikeCount(String commentId) {
    return _firestore.collection('comments').doc(commentId).collection('likes').snapshots().map((snapshot) => snapshot.size);
  }
}
