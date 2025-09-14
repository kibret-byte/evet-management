// Extension to the EnhancedAdminService for analytics and activity log functionality

import 'package:cloud_firestore/cloud_firestore.dart';

import 'enhanced_admin_service.dart';

extension AnalyticsExtension on EnhancedAdminService {

  // Analytics Stream
  Stream<Map<String, dynamic>> getAnalyticsStream(String timeRange) {
    return Stream.periodic(const Duration(seconds: 30), (count) async {
      try {
        final now = DateTime.now();
        DateTime startDate;

        switch (timeRange) {
          case '1d':
            startDate = now.subtract(const Duration(days: 1));
            break;
          case '7d':
            startDate = now.subtract(const Duration(days: 7));
            break;
          case '30d':
            startDate = now.subtract(const Duration(days: 30));
            break;
          case '90d':
            startDate = now.subtract(const Duration(days: 90));
            break;
          case '1y':
            startDate = now.subtract(const Duration(days: 365));
            break;
          default:
            startDate = now.subtract(const Duration(days: 7));
        }

        // Get user analytics
        final usersSnapshot = await FirebaseFirestore.instance
            .collection('users')
            .where('createdAt', isGreaterThan: Timestamp.fromDate(startDate))
            .get();

        final totalUsersSnapshot = await FirebaseFirestore.instance
            .collection('users')
            .count()
            .get();

        // Get event analytics
        final eventsSnapshot = await FirebaseFirestore.instance
            .collection('events')
            .where('createdAt', isGreaterThan: Timestamp.fromDate(startDate))
            .get();

        final activeEventsSnapshot = await FirebaseFirestore.instance
            .collection('events')
            .where('status', isEqualTo: 'published')
            .count()
            .get();

        // Calculate user role distribution
        final userRoles = <String, int>{};
        for (var doc in usersSnapshot.docs) {
          final role = doc.data()['role'] ?? 'user';
          userRoles[role] = (userRoles[role] ?? 0) + 1;
        }

        // Calculate event categories
        final eventCategories = <String, int>{};
        for (var doc in eventsSnapshot.docs) {
          final category = doc.data()['category'] ?? 'other';
          eventCategories[category] = (eventCategories[category] ?? 0) + 1;
        }

        // Generate mock engagement data (replace with real data)
        final engagementData = _generateMockEngagementData(timeRange);

        return {
          'totalUsers': totalUsersSnapshot.count,
          'newUsers': usersSnapshot.docs.length,
          'activeUsers': (totalUsersSnapshot.count! * 0.7).round(),
          'userGrowth': '+${(usersSnapshot.docs.length / 30 * 100).toStringAsFixed(1)}%',
          'retentionRate': 85,
          'churnRate': 15,
          'activeEvents': activeEventsSnapshot.count,
          'totalEvents': eventsSnapshot.docs.length,
          'publishedEvents': activeEventsSnapshot.count,
          'eventGrowth': '+${(eventsSnapshot.docs.length / 10 * 100).toStringAsFixed(1)}%',
          'avgAttendees': 45,
          'completionRate': 92,
          'totalRevenue': 15420,
          'revenueGrowth': '+12.5%',
          'avgSessionDuration': 24,
          'sessionGrowth': '+8.2%',
          'totalLikes': 8540,
          'totalComments': 2340,
          'totalShares': 1250,
          'avgRating': 4.6,
          'roleData': userRoles,
          'categoryData': eventCategories,
          'platformData': {'android': 45, 'ios': 35, 'web': 20},
          'userGrowthData': _generateUserGrowthData(timeRange),
          'engagementData': engagementData,
          'maxRoleCount': userRoles.values.isNotEmpty ? userRoles.values.reduce((a, b) => a > b ? a : b) : 0,
        };
      } catch (e) {
        throw Exception('Failed to load analytics: $e');
      }
    }).asyncMap((future) => future);
  }

  // Activity Log Stream
  Stream<List<Map<String, dynamic>>> getActivityLogStream({
    String? categoryFilter,
    String? actionFilter,
    String? userFilter,
    DateTimeRange? dateRange,
    String? searchQuery,
  }) {
    Query query = FirebaseFirestore.instance
        .collection('activityLog')
        .orderBy('timestamp', descending: true);

    // Apply filters
    if (categoryFilter != null) {
      query = query.where('category', isEqualTo: categoryFilter);
    }

    if (actionFilter != null) {
      query = query.where('action', isEqualTo: actionFilter);
    }

    if (userFilter != null) {
      query = query.where('userId', isEqualTo: userFilter);
    }

    if (dateRange != null) {
      query = query
          .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(dateRange.start))
          .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(dateRange.end));
    }

    return query.limit(100).snapshots().map((snapshot) {
      List<Map<String, dynamic>> activities = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();

      // Apply search filter if provided
      if (searchQuery != null && searchQuery.isNotEmpty) {
        final query = searchQuery.toLowerCase();
        activities = activities.where((activity) {
          final action = (activity['action'] ?? '').toLowerCase();
          final userName = (activity['userName'] ?? '').toLowerCase();
          final description = (activity['description'] ?? '').toLowerCase();

          return action.contains(query) ||
              userName.contains(query) ||
              description.contains(query);
        }).toList();
      }

      return activities;
    });
  }

  // Helper methods for generating mock data
  List<Map<String, dynamic>> _generateUserGrowthData(String timeRange) {
    final now = DateTime.now();
    final days = _getDaysFromTimeRange(timeRange);

    return List.generate(days, (index) {
      final date = now.subtract(Duration(days: days - index - 1));
      return {
        'date': date,
        'users': 800 + (index * 20) + (index % 3 * 10),
      };
    });
  }

  Map<String, List<Map<String, dynamic>>> _generateMockEngagementData(String timeRange) {
    final now = DateTime.now();
    final days = _getDaysFromTimeRange(timeRange);

    return {
      'likes': List.generate(days, (index) => {
        'date': now.subtract(Duration(days: days - index - 1)),
        'value': 100 + (index * 5) + (index % 4 * 8),
      }),
      'comments': List.generate(days, (index) => {
        'date': now.subtract(Duration(days: days - index - 1)),
        'value': 50 + (index * 3) + (index % 3 * 5),
      }),
      'shares': List.generate(days, (index) => {
        'date': now.subtract(Duration(days: days - index - 1)),
        'value': 25 + (index * 2) + (index % 2 * 3),
      }),
    };
  }

  int _getDaysFromTimeRange(String timeRange) {
    switch (timeRange) {
      case '1d':
        return 1;
      case '7d':
        return 7;
      case '30d':
        return 30;
      case '90d':
        return 90;
      case '1y':
        return 365;
      default:
        return 7;
    }
  }

  // Bulk operations for events
  Future<void> bulkDeleteEvents(List<String> eventIds) async {
    final batch = FirebaseFirestore.instance.batch();

    for (final eventId in eventIds) {
      final docRef = FirebaseFirestore.instance.collection('events').doc(eventId);
      batch.delete(docRef);
    }

    await batch.commit();

    // Log the bulk action
    await logActivity(
      action: 'bulk_delete_events',
      userId: 'admin',
      metadata: {
        'eventIds': eventIds,
        'count': eventIds.length,
      },
    );
  }

  Future<void> bulkUpdateEventStatus(List<String> eventIds, String newStatus) async {
    final batch = FirebaseFirestore.instance.batch();

    for (final eventId in eventIds) {
      final docRef = FirebaseFirestore.instance.collection('events').doc(eventId);
      batch.update(docRef, {
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();

    // Log the bulk action
    await logActivity(
      action: 'bulk_update_event_status',
      userId: 'admin',
      metadata: {
        'eventIds': eventIds,
        'newStatus': newStatus,
        'count': eventIds.length,
      },
    );
  }

  // Get all events stream with filters
  Stream<List<Map<String, dynamic>>> getAllEventsStream({
    String? statusFilter,
    String? categoryFilter,
  }) {
    Query query = FirebaseFirestore.instance
        .collection('events')
        .orderBy('createdAt', descending: true);

    if (statusFilter != null) {
      query = query.where('status', isEqualTo: statusFilter);
    }

    if (categoryFilter != null) {
      query = query.where('category', isEqualTo: categoryFilter);
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();
    });
  }
}

// DateTimeRange class for date filtering
class DateTimeRange {
  final DateTime start;
  final DateTime end;

  DateTimeRange({required this.start, required this.end});
}
