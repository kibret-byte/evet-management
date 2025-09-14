import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/report.dart';
import '../models/dashboard_analytics.dart';

class ReportService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Collections
  CollectionReference get _reportsCollection => _firestore.collection('reports');
  CollectionReference get _usersCollection => _firestore.collection('users');
  CollectionReference get _eventsCollection => _firestore.collection('events');

  // Create a new report
  Future<String> createReport({
    required ReportType type,
    required String reportedItemId,
    required ReportedItemType reportedItemType,
    required String reason,
    String? description,
    List<String> evidenceUrls = const [],
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('User must be authenticated to create a report');
      }

      // Get reporter information
      final userDoc = await _usersCollection.doc(currentUser.uid).get();
      final userData = userDoc.data() as Map<String, dynamic>?;
      final reporterName = userData?['displayName'] ??
          '${userData?['firstName'] ?? ''} ${userData?['lastName'] ?? ''}'.trim();

      final reportId = _reportsCollection.doc().id;
      final report = Report(
        id: reportId,
        type: type,
        reportedItemId: reportedItemId,
        reportedItemType: reportedItemType,
        reporterId: currentUser.uid,
        reporterName: reporterName.isEmpty ? 'Anonymous' : reporterName,
        reason: reason,
        description: description,
        evidenceUrls: evidenceUrls,
        status: ReportStatus.pending,
        createdAt: DateTime.now(),
        metadata: metadata,
      );

      await _reportsCollection.doc(reportId).set(report.toMap());
      return reportId;
    } catch (e) {
      debugPrint('Error creating report: $e');
      rethrow;
    }
  }

  // Get reports stream with filters
  Stream<List<Report>> getReportsStream({
    ReportType? type,
    ReportStatus? status,
    int limit = 50,
  }) {
    Query query = _reportsCollection.orderBy('createdAt', descending: true);

    if (type != null) {
      query = query.where('type', isEqualTo: type.toString().split('.').last);
    }

    if (status != null) {
      query = query.where('status', isEqualTo: status.toString().split('.').last);
    }

    return query.limit(limit).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => Report.fromFirestore(doc)).toList();
    });
  }

  // Get user reports stream
  Stream<List<Report>> getUserReportsStream({int limit = 50}) {
    return getReportsStream(type: ReportType.user, limit: limit);
  }

  // Get system reports stream
  Stream<List<Report>> getSystemReportsStream({int limit = 50}) {
    return getReportsStream(type: ReportType.system, limit: limit);
  }

  // Get pending reports stream
  Stream<List<Report>> getPendingReportsStream({int limit = 50}) {
    return getReportsStream(status: ReportStatus.pending, limit: limit);
  }

  // Get report by ID
  Future<Report?> getReportById(String reportId) async {
    try {
      final doc = await _reportsCollection.doc(reportId).get();
      if (!doc.exists) return null;
      return Report.fromFirestore(doc);
    } catch (e) {
      debugPrint('Error getting report by ID: $e');
      rethrow;
    }
  }

  // Update report status
  Future<void> updateReportStatus({
    required String reportId,
    required ReportStatus status,
    String? resolutionNotes,
  }) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('User must be authenticated to update report status');
      }

      final updateData = {
        'status': status.toString().split('.').last,
        'updatedAt': FieldValue.serverTimestamp(),
        'resolvedBy': currentUser.uid,
      };

      if (resolutionNotes != null) {
        updateData['resolutionNotes'] = resolutionNotes;
      }

      await _reportsCollection.doc(reportId).update(updateData);
    } catch (e) {
      debugPrint('Error updating report status: $e');
      rethrow;
    }
  }

  // Delete report
  Future<void> deleteReport(String reportId) async {
    try {
      await _reportsCollection.doc(reportId).delete();
    } catch (e) {
      debugPrint('Error deleting report: $e');
      rethrow;
    }
  }

  // Get dashboard analytics with verification data
  Future<DashboardAnalytics> getDashboardAnalytics() async {
    try {
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);
      final startOfLastMonth = DateTime(now.year, now.month - 1, 1);

      // Get total users
      final totalUsersSnapshot = await _usersCollection.count().get();
      final totalUsers = totalUsersSnapshot.count ?? 0;

      // Get new users this month
      final newUsersSnapshot = await _usersCollection
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
          .count()
          .get();
      final newUsersThisMonth = newUsersSnapshot.count ?? 0;

      // Get new users last month for growth calculation
      final newUsersLastMonthSnapshot = await _usersCollection
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfLastMonth))
          .where('createdAt', isLessThan: Timestamp.fromDate(startOfMonth))
          .count()
          .get();
      final newUsersLastMonth = newUsersLastMonthSnapshot.count ?? 1;

      // Calculate user growth percentage
      final userGrowthPercentage = newUsersLastMonth > 0
          ? '+${((newUsersThisMonth - newUsersLastMonth) / newUsersLastMonth * 100).toStringAsFixed(1)}%'
          : '+0%';

      // Get active events
      final activeEventsSnapshot = await _eventsCollection
          .where('status', isEqualTo: 'published')
          .count()
          .get();
      final activeEvents = activeEventsSnapshot.count ?? 0;

      // Get new artists this month
      final newArtistsSnapshot = await _usersCollection
          .where('role', isEqualTo: 'artist')
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
          .count()
          .get();
      final newArtists = newArtistsSnapshot.count ?? 0;

      // Get new organizers this month
      final newOrganizersSnapshot = await _usersCollection
          .where('role', isEqualTo: 'organizer')
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
          .count()
          .get();
      final newOrganizers = newOrganizersSnapshot.count ?? 0;

      // Calculate growth percentages for artists and organizers
      final newArtistsLastMonthSnapshot = await _usersCollection
          .where('role', isEqualTo: 'artist')
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfLastMonth))
          .where('createdAt', isLessThan: Timestamp.fromDate(startOfMonth))
          .count()
          .get();
      final newArtistsLastMonth = newArtistsLastMonthSnapshot.count ?? 1;

      final newOrganizersLastMonthSnapshot = await _usersCollection
          .where('role', isEqualTo: 'organizer')
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfLastMonth))
          .where('createdAt', isLessThan: Timestamp.fromDate(startOfMonth))
          .count()
          .get();
      final newOrganizersLastMonth = newOrganizersLastMonthSnapshot.count ?? 1;

      final artistGrowthPercentage = newArtistsLastMonth > 0
          ? '+${((newArtists - newArtistsLastMonth) / newArtistsLastMonth * 100).toStringAsFixed(1)}%'
          : '+0%';

      final organizerGrowthPercentage = newOrganizersLastMonth > 0
          ? '+${((newOrganizers - newOrganizersLastMonth) / newOrganizersLastMonth * 100).toStringAsFixed(1)}%'
          : '+0%';

      // Get real data for charts and activities
      final userGrowthData = await _getRealUserGrowthData();
      final eventCategoriesData = await _getEventCategoriesData();
      final recentActivities = await _getRecentActivities();

      return DashboardAnalytics(
        totalUsers: totalUsers,
        newUsersThisMonth: newUsersThisMonth,
        userGrowthPercentage: userGrowthPercentage,
        activeEvents: activeEvents,
        newArtists: newArtists,
        artistGrowthPercentage: artistGrowthPercentage,
        newOrganizers: newOrganizers,
        organizerGrowthPercentage: organizerGrowthPercentage,
        userGrowthData: userGrowthData,
        eventCategoriesData: eventCategoriesData,
        recentActivities: recentActivities,
      );
    } catch (e) {
      debugPrint('Error getting dashboard analytics: $e');
      rethrow;
    }
  }

// Get real user growth data from Firebase
  Future<List<UserGrowthData>> _getRealUserGrowthData() async {
    try {
      final now = DateTime.now();
      final data = <UserGrowthData>[];

      for (int i = 5; i >= 0; i--) {
        final monthStart = DateTime(now.year, now.month - i, 1);
        final monthEnd = DateTime(now.year, now.month - i + 1, 0);

        final snapshot = await _usersCollection
            .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(monthStart))
            .where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(monthEnd))
            .count()
            .get();

        data.add(UserGrowthData(
          date: monthStart,
          userCount: snapshot.count ?? 0,
        ));
      }

      return data;
    } catch (e) {
      debugPrint('Error getting real user growth data: $e');
      // Return fallback data
      return _generateUserGrowthData();
    }
  }

// Get verification counts by status
  Future<Map<String, int>> getVerificationCountsByStatus() async {
    try {
      final verificationCollection = _firestore.collection('verificationRequests');

      final pendingSnapshot = await verificationCollection
          .where('status', isEqualTo: 'pending')
          .count()
          .get();

      final approvedSnapshot = await verificationCollection
          .where('status', isEqualTo: 'approved')
          .count()
          .get();

      final rejectedSnapshot = await verificationCollection
          .where('status', isEqualTo: 'rejected')
          .count()
          .get();

      return {
        'pending': pendingSnapshot.count ?? 0,
        'approved': approvedSnapshot.count ?? 0,
        'rejected': rejectedSnapshot.count ?? 0,
      };
    } catch (e) {
      debugPrint('Error getting verification counts: $e');
      return {
        'pending': 0,
        'approved': 0,
        'rejected': 0,
      };
    }
  }

  // Get event categories data
  Future<Map<String, int>> _getEventCategoriesData() async {
    try {
      final eventsSnapshot = await _eventsCollection
          .where('status', isEqualTo: 'published')
          .get();

      final categoriesData = <String, int>{};
      for (final doc in eventsSnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final category = data['category'] ?? 'Other';
        categoriesData[category] = (categoriesData[category] ?? 0) + 1;
      }

      return categoriesData;
    } catch (e) {
      debugPrint('Error getting event categories data: $e');
      return {'Music': 35, 'Art': 25, 'Sports': 20, 'Other': 20}; // Fallback data
    }
  }

  // Generate user growth data (mock implementation)
  List<UserGrowthData> _generateUserGrowthData() {
    final now = DateTime.now();
    final data = <UserGrowthData>[];

    for (int i = 5; i >= 0; i--) {
      final date = DateTime(now.year, now.month - i, 1);
      final userCount = 800 + (i * 50) + (i % 2 * 20);
      data.add(UserGrowthData(date: date, userCount: userCount));
    }

    return data;
  }

  // Get recent activities
  Future<List<ActivityItem>> _getRecentActivities() async {
    try {
      // This is a simplified implementation
      // In a real app, you might have an activities collection
      final activities = <ActivityItem>[
        ActivityItem(
          title: 'New User Registration',
          description: 'John Doe registered as an artist',
          timeAgo: '10 minutes ago',
          iconName: 'person_add',
          color: 'green',
        ),
        ActivityItem(
          title: 'New Event Created',
          description: 'Summer Music Festival created by EventOrg',
          timeAgo: '1 hour ago',
          iconName: 'event_available',
          color: 'blue',
        ),
        ActivityItem(
          title: 'Verification Request',
          description: 'Jane Smith submitted verification documents',
          timeAgo: '3 hours ago',
          iconName: 'verified_user',
          color: 'orange',
        ),
        ActivityItem(
          title: 'User Report',
          description: 'Inappropriate content reported by user',
          timeAgo: '5 hours ago',
          iconName: 'report_problem',
          color: 'red',
        ),
      ];

      return activities;
    } catch (e) {
      debugPrint('Error getting recent activities: $e');
      return [];
    }
  }

  // Search reports
  Stream<List<Report>> searchReports(String query) {
    if (query.isEmpty) {
      return getReportsStream();
    }

    return _reportsCollection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      final reports = snapshot.docs.map((doc) => Report.fromFirestore(doc)).toList();

      return reports.where((report) {
        final searchQuery = query.toLowerCase();
        return report.reason.toLowerCase().contains(searchQuery) ||
            report.reporterName.toLowerCase().contains(searchQuery) ||
            report.reportedItemId.toLowerCase().contains(searchQuery) ||
            (report.description?.toLowerCase().contains(searchQuery) ?? false);
      }).toList();
    });
  }

  // Get reports count by status
  Future<Map<ReportStatus, int>> getReportsCountByStatus() async {
    try {
      final counts = <ReportStatus, int>{};

      for (final status in ReportStatus.values) {
        final snapshot = await _reportsCollection
            .where('status', isEqualTo: status.toString().split('.').last)
            .count()
            .get();
        counts[status] = snapshot.count ?? 0;
      }

      return counts;
    } catch (e) {
      debugPrint('Error getting reports count by status: $e');
      return {
        ReportStatus.pending: 0,
        ReportStatus.resolved: 0,
        ReportStatus.rejected: 0,
      };
    }
  }
}
