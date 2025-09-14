import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'dart:io';
import 'firebase/firebase_stoorage_service.dart';
import 'firebase/firebase_exception_handler.dart';
import '../../models/verification_request.dart';

class VerificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorageService _storageService = FirebaseStorageService();

  CollectionReference get _verificationCollection =>
      _firestore.collection('verificationRequests');

  CollectionReference get _usersCollection =>
      _firestore.collection('users');

  CollectionReference get _notificationsCollection =>
      _firestore.collection('notifications');

  // Upload files to Firebase Storage using project's storage service
  Future<List<String>> uploadVerificationDocuments(String userId, List<File> documents) async {
    try {
      List<String> downloadUrls = [];
      
      for (int i = 0; i < documents.length; i++) {
        final file = documents[i];
        final fileName = 'verification_docs/$userId/${DateTime.now().millisecondsSinceEpoch}_$i.jpg';
        
        // Use the project's FirebaseStorageService
        final downloadUrl = await _storageService.uploadImage(
          fileName,
          file,
          metadata: {
            'userId': userId,
            'uploadType': 'verification_document',
            'documentIndex': i.toString(),
          },
        );
        
        downloadUrls.add(downloadUrl);
      }
      
      return downloadUrls;
    } catch (e) {
      debugPrint('Error uploading verification documents: $e');
      throw FirebaseException(
        plugin: 'firebase_storage',
        message: FirebaseExceptionHandler.handleException(e, customMessage: 'Failed to upload verification documents'),
      );
    }
  }

  // Create notification for verification events
  Future<void> _createVerificationNotification({
    required String userId,
    required String title,
    required String message,
    required String type,
    Map<String, dynamic>? data,
  }) async {
    try {
      await _notificationsCollection.add({
        'userId': userId,
        'title': title,
        'message': message,
        'type': type,
        'data': data ?? {},
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
        'priority': 'medium',
      });
    } catch (e) {
      debugPrint('Error creating verification notification: $e');
      // Don't throw here as notification failure shouldn't break the main flow
    }
  }

  // Submit verification request with file upload
  Future<void> submitVerificationRequest({
    required String userId,
    required String userName,
    required String userEmail,
    required List<File> documents,
    String? notes,
  }) async {
    try {
      // Upload documents to Firebase Storage
      final documentUrls = await uploadVerificationDocuments(userId, documents);

      final requestId = _verificationCollection.doc().id;

      final request = VerificationRequest(
        id: requestId,
        userId: userId,
        userName: userName,
        userEmail: userEmail,
        documentUrls: documentUrls,
        notes: notes,
        status: VerificationStatus.pending,
        createdAt: DateTime.now(),
      );

      await _verificationCollection.doc(requestId).set(request.toMap());

      // Create notification for the user
      await _createVerificationNotification(
        userId: userId,
        title: 'Verification Request Submitted',
        message: 'Your artist verification request has been submitted successfully and is now under review.',
        type: 'verification_submitted',
        data: {
          'requestId': requestId,
          'status': 'pending',
          'submittedAt': DateTime.now().toIso8601String(),
        },
      );

      // Create notification for admins (you can customize this based on your admin system)
      await _createAdminNotification(
        title: 'New Verification Request',
        message: 'New artist verification request from $userName',
        type: 'verification_request_received',
        data: {
          'requestId': requestId,
          'userId': userId,
          'userName': userName,
          'userEmail': userEmail,
          'documentCount': documentUrls.length,
        },
      );
    } catch (e) {
      debugPrint('Error submitting verification request: $e');
      throw FirebaseException(
        plugin: 'cloud_firestore',
        message: FirebaseExceptionHandler.handleException(e, customMessage: 'Failed to submit verification request'),
      );
    }
  }

  // Create notification for admins
  Future<void> _createAdminNotification({
    required String title,
    required String message,
    required String type,
    Map<String, dynamic>? data,
  }) async {
    try {
      // Get all admin users (you can customize this based on your admin system)
      final adminQuery = await _usersCollection
          .where('role', isEqualTo: 'admin')
          .get();

      for (final adminDoc in adminQuery.docs) {
        final adminData = adminDoc.data() as Map<String, dynamic>;
        final adminUserId = adminDoc.id;

        await _notificationsCollection.add({
          'userId': adminUserId,
          'title': title,
          'message': message,
          'type': type,
          'data': data ?? {},
          'createdAt': FieldValue.serverTimestamp(),
          'read': false,
          'priority': 'high',
        });
      }
    } catch (e) {
      debugPrint('Error creating admin notification: $e');
      // Don't throw here as notification failure shouldn't break the main flow
    }
  }

  // Submit verification request with existing URLs (for backward compatibility)
  Future<void> submitVerificationRequestWithUrls({
    required String userId,
    required String userName,
    required String userEmail,
    required List<String> documentUrls,
    String? notes,
  }) async {
    try {
      final requestId = _verificationCollection.doc().id;

      final request = VerificationRequest(
        id: requestId,
        userId: userId,
        userName: userName,
        userEmail: userEmail,
        documentUrls: documentUrls,
        notes: notes,
        status: VerificationStatus.pending,
        createdAt: DateTime.now(),
      );

      await _verificationCollection.doc(requestId).set(request.toMap());

      // Create notification for the user
      await _createVerificationNotification(
        userId: userId,
        title: 'Verification Request Submitted',
        message: 'Your artist verification request has been submitted successfully and is now under review.',
        type: 'verification_submitted',
        data: {
          'requestId': requestId,
          'status': 'pending',
          'submittedAt': DateTime.now().toIso8601String(),
        },
      );

      // Create notification for admins
      await _createAdminNotification(
        title: 'New Verification Request',
        message: 'New artist verification request from $userName',
        type: 'verification_request_received',
        data: {
          'requestId': requestId,
          'userId': userId,
          'userName': userName,
          'userEmail': userEmail,
          'documentCount': documentUrls.length,
        },
      );
    } catch (e) {
      debugPrint('Error submitting verification request: $e');
      throw FirebaseException(
        plugin: 'cloud_firestore',
        message: FirebaseExceptionHandler.handleException(e, customMessage: 'Failed to submit verification request'),
      );
    }
  }

  // Get user's verification request
  Future<VerificationRequest?> getUserVerificationRequest(String userId) async {
    try {
      final query = await _verificationCollection
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();

      if (query.docs.isEmpty) return null;

      return VerificationRequest.fromMap(
          query.docs.first.data() as Map<String, dynamic>,
          query.docs.first.id
      );
    } catch (e) {
      debugPrint('Error getting user verification request: $e');
      throw FirebaseException(
        plugin: 'cloud_firestore',
        message: FirebaseExceptionHandler.handleException(e, customMessage: 'Failed to get user verification request'),
      );
    }
  }

  // Check if user is verified
  Future<bool> isUserVerified(String userId) async {
    try {
      final userDoc = await _usersCollection.doc(userId).get();
      if (!userDoc.exists) return false;

      final userData = userDoc.data() as Map<String, dynamic>;
      return userData['isVerified'] ?? false;
    } catch (e) {
      debugPrint('Error checking user verification status: $e');
      return false;
    }
  }

  // Get verification requests stream (for admin)
  Stream<List<VerificationRequest>> getVerificationRequestsStream(VerificationStatus status) {
    try {
      debugPrint('Setting up verification requests stream for status: ${status.toString().split('.').last}');
      return _verificationCollection
          .where('status', isEqualTo: status.toString().split('.').last)
          .snapshots()
          .map((snapshot) {
            try {
              debugPrint('Received ${snapshot.docs.length} verification requests for status: ${status.toString().split('.').last}');
              final requests = snapshot.docs
                  .map((doc) {
                    try {
                      final data = doc.data() as Map<String, dynamic>;
                      debugPrint('Processing document ${doc.id} with status: ${data['status']}');
                      return VerificationRequest.fromMap(data, doc.id);
                    } catch (e) {
                      debugPrint('Error parsing verification request document ${doc.id}: $e');
                      return null;
                    }
                  })
                  .where((request) => request != null)
                  .cast<VerificationRequest>()
                  .toList();
              // Sort in memory to avoid composite index requirement
              requests.sort((a, b) => b.createdAt.compareTo(a.createdAt));
              debugPrint('Successfully processed ${requests.length} verification requests');
              return requests;
            } catch (e) {
              debugPrint('Error processing verification requests: $e');
              return <VerificationRequest>[];
            }
          })
          .handleError((error) {
            debugPrint('Error in verification requests stream: $error');
            return <VerificationRequest>[];
          });
    } catch (e) {
      debugPrint('Error setting up verification requests stream: $e');
      // Return an empty stream with error handling
      return Stream.value(<VerificationRequest>[]);
    }
  }

  // Update verification request status (admin only)
  Future<void> updateVerificationStatus({
    required String requestId,
    required String userId,
    required VerificationStatus status,
    required String reviewedBy,
    String? rejectionReason,
  }) async {
    try {
      // Update verification request
      await _verificationCollection.doc(requestId).update({
        'status': status.toString().split('.').last,
        'reviewedBy': reviewedBy,
        'rejectionReason': rejectionReason,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // If approved, update user's verification status
      if (status == VerificationStatus.approved) {
        await _usersCollection.doc(userId).update({
          'isVerified': true,
          'verifiedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      // Get user data for notification
      final userDoc = await _usersCollection.doc(userId).get();
      final userData = userDoc.data() as Map<String, dynamic>? ?? {};
      final userName = userData['displayName'] ?? userData['name'] ?? 'Unknown User';

      // Create notification for the user based on status
      String title, message, type;
      Map<String, dynamic> data = {
        'requestId': requestId,
        'status': status.toString().split('.').last,
        'reviewedBy': reviewedBy,
        'reviewedAt': DateTime.now().toIso8601String(),
      };

      if (status == VerificationStatus.approved) {
        title = 'Verification Approved! 🎉';
        message = 'Congratulations! Your artist verification has been approved. You now have a verified badge on your profile.';
        type = 'verification_approved';
        data['action'] = 'approved';
      } else if (status == VerificationStatus.rejected) {
        title = 'Verification Request Rejected';
        message = 'Your verification request was not approved. Please review the feedback and submit a new request if needed.';
        type = 'verification_rejected';
        data['action'] = 'rejected';
        if (rejectionReason != null) {
          data['rejectionReason'] = rejectionReason;
        }
      } else {
        title = 'Verification Status Updated';
        message = 'Your verification request status has been updated.';
        type = 'verification_updated';
        data['action'] = 'updated';
      }

      await _createVerificationNotification(
        userId: userId,
        title: title,
        message: message,
        type: type,
        data: data,
      );
    } catch (e) {
      debugPrint('Error updating verification status: $e');
      throw FirebaseException(
        plugin: 'cloud_firestore',
        message: FirebaseExceptionHandler.handleException(e, customMessage: 'Failed to update verification status'),
      );
    }
  }
}
