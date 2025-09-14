import 'package:cloud_firestore/cloud_firestore.dart';

class ProfileStats {
  final int followersCount;
  final int followingCount;
  final int eventsCount;
  final DateTime lastUpdated;

  ProfileStats({
    required this.followersCount,
    required this.followingCount,
    required this.eventsCount,
    required this.lastUpdated,
  });

  factory ProfileStats.fromMap(Map<String, dynamic> data) {
    return ProfileStats(
      followersCount: data['followersCount'] ?? 0,
      followingCount: data['followingCount'] ?? 0,
      eventsCount: data['eventsCount'] ?? 0,
      lastUpdated: data['lastUpdated'] != null
          ? (data['lastUpdated'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'followersCount': followersCount,
      'followingCount': followingCount,
      'eventsCount': eventsCount,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
    };
  }

  String get formattedFollowersCount => _formatCount(followersCount);
  String get formattedFollowingCount => _formatCount(followingCount);
  String get formattedEventsCount => _formatCount(eventsCount);

  String _formatCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }
}
