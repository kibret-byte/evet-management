import 'package:flutter/material.dart';
import '../models/profile_stats.dart';
import '../services/profile_stats_service.dart';

class ProfileStatsProvider extends ChangeNotifier {
  final ProfileStatsService _statsService = ProfileStatsService();

  final Map<String, ProfileStats> _userStats = {};
  final Map<String, bool> _followingStatus = {};
  bool _isLoading = false;
  String? _error;

  // Getters
  bool get isLoading => _isLoading;
  String? get error => _error;

  ProfileStats? getUserStats(String userId) => _userStats[userId];
  bool isFollowing(String currentUserId, String targetUserId) =>
      _followingStatus['${currentUserId}_$targetUserId'] ?? false;

  // Load user stats
  Future<void> loadUserStats(String userId) async {
    try {
      _isLoading = true;
      _error = null;
      // Defer notifyListeners to avoid calling during build
      Future.microtask(() => notifyListeners());

      final stats = await _statsService.getProfileStats(userId);
      _userStats[userId] = stats;

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
    }
  }

  // Toggle follow status
  Future<void> toggleFollow(String currentUserId, String targetUserId) async {
    try {
      await _statsService.toggleFollow(currentUserId, targetUserId);

      // Update local follow status
      final followKey = '${currentUserId}_$targetUserId';
      _followingStatus[followKey] = !(_followingStatus[followKey] ?? false);

      // Refresh stats for both users
      await loadUserStats(currentUserId);
      await loadUserStats(targetUserId);

      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Check follow status
  Future<void> checkFollowStatus(String currentUserId, String targetUserId) async {
    try {
      final isFollowing = await _statsService.isFollowing(currentUserId, targetUserId);
      _followingStatus['${currentUserId}_$targetUserId'] = isFollowing;
      notifyListeners();
    } catch (e) {
      debugPrint('Error checking follow status: $e');
    }
  }

  // Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }
}
