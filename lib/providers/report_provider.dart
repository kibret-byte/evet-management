import 'package:flutter/foundation.dart';
import '../models/report.dart';
import '../models/dashboard_analytics.dart';
import '../services/report_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ReportProvider extends ChangeNotifier {
  final ReportService _reportService = ReportService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // State variables
  List<Report> _userReports = [];
  List<Report> _systemReports = [];
  List<Report> _allReports = [];
  DashboardAnalytics? _dashboardAnalytics;
  Map<ReportStatus, int> _reportsCountByStatus = {};

  bool _isLoading = false;
  bool _isDashboardLoading = false;
  String? _error;

  // Getters
  List<Report> get userReports => _userReports;
  List<Report> get systemReports => _systemReports;
  List<Report> get allReports => _allReports;
  DashboardAnalytics? get dashboardAnalytics => _dashboardAnalytics;
  Map<ReportStatus, int> get reportsCountByStatus => _reportsCountByStatus;

  bool get isLoading => _isLoading;
  bool get isDashboardLoading => _isDashboardLoading;
  String? get error => _error;

  // Filtered reports
  List<Report> get pendingReports => _allReports.where((r) => r.isPending).toList();
  List<Report> get resolvedReports => _allReports.where((r) => r.isResolved).toList();
  List<Report> get rejectedReports => _allReports.where((r) => r.isRejected).toList();

  // Verification counts
  Map<String, int> _verificationCounts = {};
  Map<String, int> get verificationCounts => _verificationCounts;

  // Real-time stat streams
  Stream<int> get totalUsersStream => _firestore.collection('users').snapshots().map((s) => s.docs.length);
  Stream<int> get activeEventsStream => _firestore.collection('events').where('status', whereIn: ['active', 'upcoming', 'published']).snapshots().map((s) => s.docs.length);
  Stream<int> get newServiceProvidersStream => _firestore.collection('users').where('role', isEqualTo: 'serviceProvider').snapshots().map((s) => s.docs.length);
  Stream<int> get newClientsStream => _firestore.collection('users').where('role', isEqualTo: 'client').snapshots().map((s) => s.docs.length);
  Stream<Map<String, int>> get eventCategoriesStream => _firestore.collection('events').snapshots().map((snapshot) {
    final Map<String, int> categories = {};
    for (var doc in snapshot.docs) {
      final category = doc['category'] ?? 'Other';
      categories[category] = (categories[category] ?? 0) + 1;
    }
    return categories;
  });

  // Initialize provider
  void initialize() {
    loadDashboardAnalytics();
    loadReportsCountByStatus();
    loadVerificationCounts(); // Add this line
  }

  // Load dashboard analytics
  Future<void> loadDashboardAnalytics() async {
    try {
      _isDashboardLoading = true;
      _error = null;
      notifyListeners();

      _dashboardAnalytics = await _reportService.getDashboardAnalytics();
    } catch (e) {
      _error = e.toString();
      debugPrint('Error loading dashboard analytics: $e');
    } finally {
      _isDashboardLoading = false;
      notifyListeners();
    }
  }

  // Load reports count by status
  Future<void> loadReportsCountByStatus() async {
    try {
      _reportsCountByStatus = await _reportService.getReportsCountByStatus();
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading reports count: $e');
    }
  }

  // Load verification counts by status
  Future<void> loadVerificationCounts() async {
    try {
      _verificationCounts = await _reportService.getVerificationCountsByStatus();
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading verification counts: $e');
    }
  }

  // Get user reports stream
  Stream<List<Report>> getUserReportsStream() {
    return _reportService.getUserReportsStream();
  }

  // Get system reports stream
  Stream<List<Report>> getSystemReportsStream() {
    return _reportService.getSystemReportsStream();
  }

  // Get all reports stream
  Stream<List<Report>> getAllReportsStream() {
    return _reportService.getReportsStream();
  }

  // Get pending reports stream
  Stream<List<Report>> getPendingReportsStream() {
    return _reportService.getPendingReportsStream();
  }

  // Create a new report
  Future<String?> createReport({
    required ReportType type,
    required String reportedItemId,
    required ReportedItemType reportedItemType,
    required String reason,
    String? description,
    List<String> evidenceUrls = const [],
    Map<String, dynamic>? metadata,
  }) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final reportId = await _reportService.createReport(
        type: type,
        reportedItemId: reportedItemId,
        reportedItemType: reportedItemType,
        reason: reason,
        description: description,
        evidenceUrls: evidenceUrls,
        metadata: metadata,
      );

      // Refresh counts after creating a report
      loadReportsCountByStatus();

      return reportId;
    } catch (e) {
      _error = e.toString();
      debugPrint('Error creating report: $e');
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Update report status
  Future<bool> updateReportStatus({
    required String reportId,
    required ReportStatus status,
    String? resolutionNotes,
  }) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _reportService.updateReportStatus(
        reportId: reportId,
        status: status,
        resolutionNotes: resolutionNotes,
      );

      // Refresh counts after updating status
      loadReportsCountByStatus();

      return true;
    } catch (e) {
      _error = e.toString();
      debugPrint('Error updating report status: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Get report by ID
  Future<Report?> getReportById(String reportId) async {
    try {
      return await _reportService.getReportById(reportId);
    } catch (e) {
      _error = e.toString();
      debugPrint('Error getting report by ID: $e');
      return null;
    }
  }

  // Delete report
  Future<bool> deleteReport(String reportId) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _reportService.deleteReport(reportId);

      // Refresh counts after deleting
      loadReportsCountByStatus();

      return true;
    } catch (e) {
      _error = e.toString();
      debugPrint('Error deleting report: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Search reports
  Stream<List<Report>> searchReports(String query) {
    return _reportService.searchReports(query);
  }

  // Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  // Refresh all data
  Future<void> refresh() async {
    await Future.wait([
      loadDashboardAnalytics(),
      loadReportsCountByStatus(),
      loadVerificationCounts(), // Add this line
    ]);
  }

  Stream<Map<String, double>> get userRetentionStream async* {
    DateTime? parseDate(dynamic value) {
      if (value == null) return null;
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      if (value is String) {
        try {
          // Handle different date formats
          if (value.contains('T')) {
            return DateTime.parse(value);
          } else if (value.contains('-')) {
            return DateTime.parse(value);
          } else {
            // If it's a numeric string, try to parse as timestamp
            try {
              final timestamp = int.tryParse(value);
              if (timestamp != null) {
                return DateTime.fromMillisecondsSinceEpoch(timestamp);
              }
            } catch (_) {
              // Ignore parsing errors for numeric strings
            }
            return null;
          }
        } catch (e) {
          debugPrint('Error parsing date: $value - $e');
          return null;
        }
      }
      return null;
    }

    try {
      final usersSnapshot = await _firestore.collection('users').get();
      int total = usersSnapshot.docs.length;
      int day1 = 0, day7 = 0, day30 = 0;

      for (var doc in usersSnapshot.docs) {
        try {
          final data = doc.data() as Map<String, dynamic>;
          
          // Safely get createdAt field
          DateTime? createdAt;
          if (data.containsKey('createdAt') && data['createdAt'] != null) {
            createdAt = parseDate(data['createdAt']);
          }
          
          // If no createdAt, skip this user
          if (createdAt == null) {
            debugPrint('Skipping user ${doc.id} - no createdAt field');
            continue;
          }
          
          // Safely get lastActive field, use createdAt as fallback
          DateTime? lastActive;
          if (data.containsKey('lastActive') && data['lastActive'] != null) {
            lastActive = parseDate(data['lastActive']);
          }
          lastActive ??= createdAt;
          
          if (lastActive == null) continue;

          if (lastActive.difference(createdAt).inDays >= 1) day1++;
          if (lastActive.difference(createdAt).inDays >= 7) day7++;
          if (lastActive.difference(createdAt).inDays >= 30) day30++;
        } catch (e) {
          debugPrint('Error processing user document: ${doc.id} - $e');
          continue;
        }
      }

      yield {
        'Day 1': total > 0 ? (day1 / total * 100) : 0,
        'Day 7': total > 0 ? (day7 / total * 100) : 0,
        'Day 30': total > 0 ? (day30 / total * 100) : 0,
      };
    } catch (e) {
      debugPrint('Error in userRetentionStream: $e');
      yield {
        'Day 1': 0,
        'Day 7': 0,
        'Day 30': 0,
      };
    }
  }
}
