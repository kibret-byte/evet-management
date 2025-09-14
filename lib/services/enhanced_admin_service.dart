import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class EnhancedAdminService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // In-memory cache for user list
  List<Map<String, dynamic>>? _cachedUsers;

  List<Map<String, dynamic>>? get cachedUsers => _cachedUsers;

  // Real-time dashboard statistics
  Stream<Map<String, dynamic>> getDashboardStatsStream() {
    return Stream.periodic(const Duration(seconds: 30), (i) => i)
        .asyncMap((_) => _fetchDashboardStats());
  }

  Future<Map<String, dynamic>> _fetchDashboardStats() async {
    try {
      final futures = await Future.wait([
        _getTotalUsers(),
        _getActiveEvents(),
        _getPendingVerifications(),
        _getPendingReports(),
        _getNewUsersThisMonth(),
        _getNewEventsThisMonth(),
      ]);

      return {
        'totalUsers': futures[0],
        'activeEvents': futures[1],
        'pendingVerifications': futures[2],
        'pendingReports': futures[3],
        'newUsersThisMonth': futures[4],
        'newEventsThisMonth': futures[5],
        'lastUpdated': DateTime.now(),
      };
    } catch (e) {
      debugPrint('Error fetching dashboard stats: $e');
      return {
        'totalUsers': 0,
        'activeEvents': 0,
        'pendingVerifications': 0,
        'pendingReports': 0,
        'newUsersThisMonth': 0,
        'newEventsThisMonth': 0,
        'lastUpdated': DateTime.now(),
        'error': e.toString(),
      };
    }
  }

  Future<int> _getTotalUsers() async {
    final snapshot = await _firestore.collection('users').count().get();
    return snapshot.count ?? 0;
  }

  Future<int> _getActiveEvents() async {
    final now = DateTime.now();
    final snapshot = await _firestore
        .collection('events')
        .where('status', whereIn: ['upcoming', 'published'])
        .where('endDate', isGreaterThan: now)
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  Future<int> _getPendingVerifications() async {
    final snapshot = await _firestore
        .collection('verificationRequests')
        .where('status', isEqualTo: 'pending')
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  Future<int> _getPendingReports() async {
    final snapshot = await _firestore
        .collection('reports')
        .where('status', isEqualTo: 'pending')
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  Future<int> _getNewUsersThisMonth() async {
    final startOfMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
    final snapshot = await _firestore
        .collection('users')
        .where('createdAt', isGreaterThanOrEqualTo: startOfMonth)
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  Future<int> _getNewEventsThisMonth() async {
    final startOfMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
    final snapshot = await _firestore
        .collection('events')
        .where('createdAt', isGreaterThanOrEqualTo: startOfMonth)
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  // Optimized real-time user activity stream with caching
  Stream<List<Map<String, dynamic>>> getRecentActivityStream() {
    return _firestore
        .collection('activityLogs')
        .orderBy('timestamp', descending: true)
        .limit(10) // Reduced from 20 to 10 for better performance
        .snapshots()
        .map((snapshot) {
      debugPrint('📊 Recent Activity: Fetched ${snapshot.docs.length} items');
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    }).handleError((error) {
      debugPrint('❌ Error fetching recent activity: $error');
      return <Map<String, dynamic>>[];
    });
  }

  // Enhanced user management with real-time updates
  Stream<List<Map<String, dynamic>>> getAllUsersStream({
    String? searchQuery,
    String? roleFilter,
    bool? verificationFilter,
  }) {
    Query query = _firestore.collection('users');

    if (roleFilter != null && roleFilter.isNotEmpty) {
      query = query.where('role', isEqualTo: roleFilter);
    }

    if (verificationFilter != null) {
      query = query.where('isVerified', isEqualTo: verificationFilter);
    }

    return query
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      List<Map<String, dynamic>> users = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();

      // Apply search filter on client side
      if (searchQuery != null && searchQuery.isNotEmpty) {
        users = users.where((user) {
          final name = '${user['firstName'] ?? ''} ${user['lastName'] ?? ''}'.toLowerCase();
          final email = (user['email'] ?? '').toLowerCase();
          final query = searchQuery.toLowerCase();
          return name.contains(query) || email.contains(query);
        }).toList();
      }

      _cachedUsers = users; // cache the result
      return users;
    });
  }

  // Enhanced event management
  Stream<List<Map<String, dynamic>>> getAllEventsStream({
    String? statusFilter,
    String? categoryFilter,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    Query query = _firestore.collection('events');

    if (statusFilter != null && statusFilter.isNotEmpty) {
      query = query.where('status', isEqualTo: statusFilter);
    }

    if (categoryFilter != null && categoryFilter.isNotEmpty) {
      query = query.where('category', isEqualTo: categoryFilter);
    }

    if (startDate != null) {
      query = query.where('startDate', isGreaterThanOrEqualTo: startDate);
    }

    if (endDate != null) {
      query = query.where('endDate', isLessThanOrEqualTo: endDate);
    }

    return query
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();
    });
  }

  // Bulk operations
  Future<void> bulkUpdateUserStatus(List<String> userIds, bool isActive) async {
    final batch = _firestore.batch();

    for (final userId in userIds) {
      final userRef = _firestore.collection('users').doc(userId);
      batch.update(userRef, {
        'isActive': isActive,
        'lastStatusUpdate': FieldValue.serverTimestamp(),
        'statusUpdatedBy': _auth.currentUser?.uid,
      });
    }

    await batch.commit();
  }

  Future<void> bulkDeleteEvents(List<String> eventIds) async {
    final batch = _firestore.batch();

    for (final eventId in eventIds) {
      final eventRef = _firestore.collection('events').doc(eventId);
      batch.delete(eventRef);
    }

    await batch.commit();
  }

  // Advanced analytics
  Future<Map<String, dynamic>> getAdvancedAnalytics({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    startDate ??= DateTime.now().subtract(const Duration(days: 30));
    endDate ??= DateTime.now();

    try {
      final futures = await Future.wait([
        _getUserGrowthData(startDate, endDate),
        _getEventCategoryData(startDate, endDate),
        _getEngagementMetrics(startDate, endDate),
        _getRevenueMetrics(startDate, endDate),
      ]);

      return {
        'userGrowth': futures[0],
        'eventCategories': futures[1],
        'engagement': futures[2],
        'revenue': futures[3],
      };
    } catch (e) {
      debugPrint('Error fetching advanced analytics: $e');
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> _getUserGrowthData(DateTime start, DateTime end) async {
    final snapshot = await _firestore
        .collection('users')
        .where('createdAt', isGreaterThanOrEqualTo: start)
        .where('createdAt', isLessThanOrEqualTo: end)
        .orderBy('createdAt')
        .get();

    // Group by day
    final Map<String, int> dailyGrowth = {};
    for (final doc in snapshot.docs) {
      final data = doc.data();
      final createdAt = (data['createdAt'] as Timestamp).toDate();
      final dayKey = '${createdAt.year}-${createdAt.month.toString().padLeft(2, '0')}-${createdAt.day.toString().padLeft(2, '0')}';
      dailyGrowth[dayKey] = (dailyGrowth[dayKey] ?? 0) + 1;
    }

    return dailyGrowth.entries.map((entry) => {
      'date': entry.key,
      'count': entry.value,
    }).toList();
  }

  Future<List<Map<String, dynamic>>> _getEventCategoryData(DateTime start, DateTime end) async {
    final snapshot = await _firestore
        .collection('events')
        .where('createdAt', isGreaterThanOrEqualTo: start)
        .where('createdAt', isLessThanOrEqualTo: end)
        .get();

    final Map<String, int> categoryCount = {};
    for (final doc in snapshot.docs) {
      final data = doc.data();
      final category = data['category'] ?? 'Other';
      categoryCount[category] = (categoryCount[category] ?? 0) + 1;
    }

    return categoryCount.entries.map((entry) => {
      'category': entry.key,
      'count': entry.value,
    }).toList();
  }

  Future<Map<String, dynamic>> _getEngagementMetrics(DateTime start, DateTime end) async {
    final likesSnapshot = await _firestore
        .collection('likes')
        .where('likedAt', isGreaterThanOrEqualTo: start)
        .where('likedAt', isLessThanOrEqualTo: end)
        .count()
        .get();

    final commentsSnapshot = await _firestore
        .collection('comments')
        .where('createdAt', isGreaterThanOrEqualTo: start)
        .where('createdAt', isLessThanOrEqualTo: end)
        .count()
        .get();

    return {
      'totalLikes': likesSnapshot.count ?? 0,
      'totalComments': commentsSnapshot.count ?? 0,
    };
  }

  Future<Map<String, dynamic>> _getRevenueMetrics(DateTime start, DateTime end) async {
    final subscriptionsSnapshot = await _firestore
        .collection('subscriptions')
        .where('createdAt', isGreaterThanOrEqualTo: start)
        .where('createdAt', isLessThanOrEqualTo: end)
        .where('subscriptionStatus', isEqualTo: 'active')
        .get();

    double totalRevenue = 0;
    final Map<String, int> planCounts = {};

    for (final doc in subscriptionsSnapshot.docs) {
      final data = doc.data();
      final plan = data['plan'] ?? 'free';
      planCounts[plan] = (planCounts[plan] ?? 0) + 1;

      // Calculate revenue based on plan
      switch (plan) {
        case 'basic':
          totalRevenue += 9.99;
          break;
        case 'premium':
          totalRevenue += 19.99;
          break;
        case 'enterprise':
          totalRevenue += 49.99;
          break;
      }
    }

    return {
      'totalRevenue': totalRevenue,
      'planDistribution': planCounts,
    };
  }

  // System health monitoring
  Stream<Map<String, dynamic>> getSystemHealthStream() {
    return Stream.periodic(const Duration(minutes: 5), (i) => i)
        .asyncMap((_) => _checkSystemHealth());
  }

  Future<Map<String, dynamic>> _checkSystemHealth() async {
    try {
      final startTime = DateTime.now();

      // Test database connectivity
      await _firestore.collection('users').limit(1).get();
      final dbLatency = DateTime.now().difference(startTime).inMilliseconds;

      // Check for failed operations in the last hour
      final oneHourAgo = DateTime.now().subtract(const Duration(hours: 1));
      final errorLogsSnapshot = await _firestore
          .collection('errorLogs')
          .where('timestamp', isGreaterThan: oneHourAgo)
          .count()
          .get();

      return {
        'status': 'healthy',
        'dbLatency': dbLatency,
        'recentErrors': errorLogsSnapshot.count ?? 0,
        'lastChecked': DateTime.now(),
      };
    } catch (e) {
      return {
        'status': 'unhealthy',
        'error': e.toString(),
        'lastChecked': DateTime.now(),
      };
    }
  }

  // Activity logging
  Future<void> logActivity({
    required String action,
    required String userId,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      await _firestore.collection('activityLogs').add({
        'action': action,
        'userId': userId,
        'adminId': _auth.currentUser?.uid,
        'timestamp': FieldValue.serverTimestamp(),
        'metadata': metadata ?? {},
      });
    } catch (e) {
      debugPrint('Error logging activity: $e');
    }
  }

  // Real-time stat streams for dashboard cards
  Stream<int> getActiveEventsStream() => _firestore
      .collection('events')
      .where('status', whereIn: ['upcoming', 'published'])
      .where('endDate', isGreaterThan: DateTime.now())
      .snapshots()
      .map((snapshot) => snapshot.docs.length);

  Stream<int> getTotalUsersStream() => _firestore
      .collection('users')
      .snapshots()
      .map((snapshot) => snapshot.docs.length);

  Stream<int> getPendingVerificationsStream() => _firestore
      .collection('verificationRequests')
      .where('status', isEqualTo: 'pending')
      .snapshots()
      .map((snapshot) => snapshot.docs.length);

  Stream<int> getActiveMonthlySubscribersStream() => _firestore
      .collection('users')
      .where('subscriptionStatus', isEqualTo: 'active')
      .where('subscriptionType', isEqualTo: 'monthly')
      .where('role', whereIn: ['serviceProvider', 'client'])
      .snapshots()
      .map((snapshot) => snapshot.docs.length);

  // Efficient stream for active events trend (last 6 months)
  Stream<List<int>> getActiveEventsLast6MonthsStream() async* {
    final now = DateTime.now();
    final List<int> counts = [];
    // Batch fetch all events in the last 6 months
    final start = DateTime(now.year, now.month - 5, 1);
    final snapshot = await _firestore
        .collection('events')
        .where('status', whereIn: ['upcoming', 'published'])
        .where('startDate', isGreaterThanOrEqualTo: start)
        .get();
    for (int i = 5; i >= 0; i--) {
      final monthStart = DateTime(now.year, now.month - i, 1);
      final monthEnd = (i == 0)
          ? now
          : DateTime(now.year, now.month - i + 1, 1).subtract(const Duration(days: 1));
      final count = snapshot.docs.where((doc) {
        final ts = doc['startDate'];
        if (ts == null) return false;
        final date = ts is Timestamp ? ts.toDate() : DateTime.tryParse(ts.toString());
        return date != null && date.isAfter(monthStart.subtract(const Duration(seconds: 1))) && date.isBefore(monthEnd.add(const Duration(days: 1)));
      }).length;
      counts.add(count);
    }
    yield counts;
  }

  // Efficient stream for revenue trend (last 6 months)
  Stream<List<double>> getRevenueLast6MonthsStream() async* {
    final now = DateTime.now();
    final List<double> revenue = [];
    // Batch fetch all subscriptions in the last 6 months
    final start = DateTime(now.year, now.month - 5, 1);
    final snapshot = await _firestore
        .collection('subscriptions')
        .where('createdAt', isGreaterThanOrEqualTo: start)
        .where('status', isEqualTo: 'active')
        .get();
    for (int i = 5; i >= 0; i--) {
      final monthStart = DateTime(now.year, now.month - i, 1);
      final monthEnd = (i == 0)
          ? now
          : DateTime(now.year, now.month - i + 1, 1).subtract(const Duration(days: 1));
      double total = 0;
      for (var doc in snapshot.docs) {
        final ts = doc['createdAt'];
        final price = doc['price'] ?? 0;
        final date = ts is Timestamp ? ts.toDate() : DateTime.tryParse(ts.toString());
        if (date != null && date.isAfter(monthStart.subtract(const Duration(seconds: 1))) && date.isBefore(monthEnd.add(const Duration(days: 1)))) {
          total += (price is int) ? price.toDouble() : (price is double) ? price : 0.0;
        }
      }
      revenue.add(total);
    }
    yield revenue;
  }
}
