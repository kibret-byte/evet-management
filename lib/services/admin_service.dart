import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:final_event/services/firebase/firebase_exception_handler.dart' show FirebaseExceptionHandler;
import 'package:firebase_auth/firebase_auth.dart';


class AdminService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseExceptionHandler _exceptionHandler = FirebaseExceptionHandler();


  // Get verification requests
  Future<List<Map<String, dynamic>>> getVerificationRequests({
    String status = 'pending',
  }) async {

    try {
      final snapshot = await _firestore
          .collection('verificationRequests')
          .where('status', isEqualTo: status)
          .orderBy('timestamp', descending: true)
          .get();

      List<Map<String, dynamic>> requests = [];

      for (var doc in snapshot.docs) {
        final data = doc.data();
        data['id'] = doc.id;

        // Get user details
        if (data.containsKey('userId')) {
          final userDoc = await _firestore.collection('users').doc(data['userId']).get();
          if (userDoc.exists) {
            data['userDetails'] = userDoc.data();
          }
        }

        requests.add(data);
      }

      return requests;
    } catch (e) {
      FirebaseExceptionHandler.handleException(e);
      rethrow;
    }
  }

  // Approve or reject verification request
  Future<void> processVerificationRequest(String requestId, String decision, String? rejectionReason) async {
    try {
      final requestDoc = await _firestore.collection('verificationRequests').doc(requestId).get();

      if (!requestDoc.exists) {
        throw Exception('Verification request not found');
      }

      final requestData = requestDoc.data()!;
      final userId = requestData['userId'];

      // Update request status
      await _firestore.collection('verificationRequests').doc(requestId).update({
        'status': decision,
        'processedBy': _auth.currentUser?.uid,
        'processedAt': FieldValue.serverTimestamp(),
        if (rejectionReason != null) 'rejectionReason': rejectionReason,
      });

      // If approved, update user's verification status
      if (decision == 'approved') {
        await _firestore.collection('users').doc(userId).update({
          'isVerified': true,
          'verifiedAt': FieldValue.serverTimestamp(),
        });

        // Also update the user's profile document if it exists
        final profileDoc = await _firestore.collection('profiles').doc(userId).get();
        if (profileDoc.exists) {
          await _firestore.collection('profiles').doc(userId).update({
            'isVerified': true,
            'verifiedAt': FieldValue.serverTimestamp(),
          });
        }
      }
    } catch (e) {
      FirebaseExceptionHandler.handleException(e);
      rethrow;
    }
  }

  Future<void> updateUserStatus(String userId, bool isActive) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'isActive': isActive,
        'lastStatusUpdate': FieldValue.serverTimestamp(),
        'statusUpdatedBy': _auth.currentUser?.uid,
      });
    } catch (e) {
      FirebaseExceptionHandler.handleException(e);
      rethrow;
    }
  }

  // Bulk update user status
  Future<void> bulkUpdateUserStatus(List<String> userIds, bool isActive) async {
    try {
      final batch = _firestore.batch();
      
      for (String userId in userIds) {
        final docRef = _firestore.collection('users').doc(userId);
        batch.update(docRef, {
          'isActive': isActive,
          'lastStatusUpdate': FieldValue.serverTimestamp(),
          'statusUpdatedBy': _auth.currentUser?.uid,
        });
      }
      
      await batch.commit();
    } catch (e) {
      FirebaseExceptionHandler.handleException(e);
      rethrow;
    }
  }

  // Get user status information
  Future<Map<String, dynamic>> getUserStatus(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (doc.exists) {
        final data = doc.data()!;
        return {
          'isActive': data['isActive'] ?? true,
          'lastStatusUpdate': data['lastStatusUpdate'],
          'statusUpdatedBy': data['statusUpdatedBy'],
          'email': data['email'],
          'displayName': data['displayName'],
          'role': data['role'],
        };
      }
      throw Exception('User not found');
    } catch (e) {
      FirebaseExceptionHandler.handleException(e);
      rethrow;
    }
  }

  // Get all deactivated users
  Future<List<Map<String, dynamic>>> getDeactivatedUsers() async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .where('isActive', isEqualTo: false)
          .get();
      
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          ...data,
        };
      }).toList();
    } catch (e) {
      FirebaseExceptionHandler.handleException(e);
      rethrow;
    }
  }

  // Get admin dashboard statistics
  Future<Map<String, dynamic>> getDashboardStats() async {
    try {
      // Get total users count
      final usersSnapshot = await _firestore.collection('users').count().get();
      final totalUsers = usersSnapshot.count;

      // Get active events count
      final eventsSnapshot = await _firestore
          .collection('events')
          .where('status', isEqualTo: 'active')
          .count()
          .get();
      final activeEvents = eventsSnapshot.count;

      // Get pending verification requests count
      final requestsSnapshot = await _firestore
          .collection('verificationRequests')
          .where('status', isEqualTo: 'pending')
          .count()
          .get();
      final pendingRequests = requestsSnapshot.count;

      return {
        'totalUsers': totalUsers,
        'activeEvents': activeEvents,
        'pendingRequests': pendingRequests,
      };
    } catch (e) {
      FirebaseExceptionHandler.handleException(e);
      return {
        'totalUsers': 0,
        'activeEvents': 0,
        'pendingRequests': 0,
      };
    }
  }

  // Generate reports
  Future<Map<String, dynamic>> generateReport(String reportType, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final now = DateTime.now();
      startDate ??= now.subtract(const Duration(days: 30));
      endDate ??= now;

      Map<String, dynamic> reportData = {};

      switch (reportType) {
        case 'users':
        // Get user registration data
          final usersSnapshot = await _firestore
              .collection('users')
              .where('createdAt', isGreaterThanOrEqualTo: startDate)
              .where('createdAt', isLessThanOrEqualTo: endDate)
              .get();

          // Count users by role
          Map<String, int> usersByRole = {};
          for (var doc in usersSnapshot.docs) {
            final data = doc.data();
            final role = data['role'] ?? 'unknown';
            usersByRole[role] = (usersByRole[role] ?? 0) + 1;
          }

          reportData = {
            'totalUsers': usersSnapshot.docs.length,
            'usersByRole': usersByRole,
          };
          break;

        case 'events':
        // Get events data
          final eventsSnapshot = await _firestore
              .collection('events')
              .where('dateTime', isGreaterThanOrEqualTo: startDate)
              .where('dateTime', isLessThanOrEqualTo: endDate)
              .get();

          // Count events by status
          Map<String, int> eventsByStatus = {};
          for (var doc in eventsSnapshot.docs) {
            final data = doc.data();
            final status = data['status'] ?? 'unknown';
            eventsByStatus[status] = (eventsByStatus[status] ?? 0) + 1;
          }

          reportData = {
            'totalEvents': eventsSnapshot.docs.length,
            'eventsByStatus': eventsByStatus,
          };
          break;

        case 'verifications':
        // Get verification requests data
          final requestsSnapshot = await _firestore
              .collection('verificationRequests')
              .where('timestamp', isGreaterThanOrEqualTo: startDate)
              .where('timestamp', isLessThanOrEqualTo: endDate)
              .get();

          // Count requests by status
          Map<String, int> requestsByStatus = {};
          for (var doc in requestsSnapshot.docs) {
            final data = doc.data();
            final status = data['status'] ?? 'unknown';
            requestsByStatus[status] = (requestsByStatus[status] ?? 0) + 1;
          }

          reportData = {
            'totalRequests': requestsSnapshot.docs.length,
            'requestsByStatus': requestsByStatus,
          };
          break;
      }

      return reportData;
    } catch (e) {
      FirebaseExceptionHandler.handleException(e);
      rethrow;
    }
  }
}
// TODO Implement this library.
