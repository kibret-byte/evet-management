import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/profile_stats.dart';

class ProfileStatsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference get _statsCollection => _firestore.collection('profile_stats');
  CollectionReference get _followersCollection => _firestore.collection('followers');
  CollectionReference get _eventsCollection => _firestore.collection('events');

  // Get real-time profile stats
  Future<ProfileStats> getProfileStats(String userId) async {
    try {
      // Get followers count
      final followersQuery = await _followersCollection
          .where('followedUserId', isEqualTo: userId)
          .get();
      final followersCount = followersQuery.docs.length;

      // Get following count
      final followingQuery = await _followersCollection
          .where('followerUserId', isEqualTo: userId)
          .get();
      final followingCount = followingQuery.docs.length;

      // Get events count
      final eventsQuery = await _eventsCollection
          .where('artistId', isEqualTo: userId)
          .get();
      final eventsCount = eventsQuery.docs.length;

      final stats = ProfileStats(
        followersCount: followersCount,
        followingCount: followingCount,
        eventsCount: eventsCount,
        lastUpdated: DateTime.now(),
      );

      // Cache the stats
      await _cacheStats(userId, stats);

      return stats;
    } catch (e) {
      debugPrint('Error getting profile stats: $e');
      // Return cached stats if available
      return await _getCachedStats(userId);
    }
  }

  // Get cached stats
  Future<ProfileStats> _getCachedStats(String userId) async {
    try {
      final doc = await _statsCollection.doc(userId).get();
      if (doc.exists) {
        return ProfileStats.fromMap(doc.data() as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('Error getting cached stats: $e');
    }

    // Return default stats if no cache
    return ProfileStats(
      followersCount: 0,
      followingCount: 0,
      eventsCount: 0,
      lastUpdated: DateTime.now(),
    );
  }

  // Cache stats
  Future<void> _cacheStats(String userId, ProfileStats stats) async {
    try {
      await _statsCollection.doc(userId).set(stats.toMap());
    } catch (e) {
      debugPrint('Error caching stats: $e');
    }
  }

  // Get stats stream for real-time updates
  Stream<ProfileStats> getProfileStatsStream(String userId) {
    return Stream.periodic(const Duration(minutes: 5), (_) => getProfileStats(userId))
        .asyncMap((future) => future);
  }

  // Follow/Unfollow user
  Future<void> toggleFollow(String currentUserId, String targetUserId) async {
    try {
      final followId = '${currentUserId}_$targetUserId';
      final followDoc = await _followersCollection.doc(followId).get();

      if (followDoc.exists) {
        // Unfollow
        await _followersCollection.doc(followId).delete();
      } else {
        // Follow
        await _followersCollection.doc(followId).set({
          'followerUserId': currentUserId,
          'followedUserId': targetUserId,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      debugPrint('Error toggling follow: $e');
      rethrow;
    }
  }

  // Check if user is following another user
  Future<bool> isFollowing(String currentUserId, String targetUserId) async {
    try {
      final followId = '${currentUserId}_$targetUserId';
      final followDoc = await _followersCollection.doc(followId).get();
      return followDoc.exists;
    } catch (e) {
      debugPrint('Error checking follow status: $e');
      return false;
    }
  }
}
