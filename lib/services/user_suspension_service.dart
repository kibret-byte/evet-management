import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/user_suspension.dart';
import 'firebase/firebase_core_service.dart';

class UserSuspensionService {
  final FirebaseCoreService _coreService;
  
  static final UserSuspensionService _instance = UserSuspensionService._internal();
  factory UserSuspensionService() => _instance;
  
  UserSuspensionService._internal() : _coreService = FirebaseCoreService();

  CollectionReference get _suspensionsCollection {
    if (!_coreService.isInitialized) {
      throw FirebaseException(
        plugin: 'firebase_core',
        message: 'Firebase not initialized. Call initialize() first.',
      );
    }
    return _coreService.firestore.collection('user_suspensions');
  }

  // Suspend a user
  Future<void> suspendUser({
    required String userId,
    required String moderatorId,
    required SuspensionType type,
    required String reason,
    DateTime? suspendedUntil,
    String? moderatorNotes,
    String? reportId,
  }) async {
    try {
      final suspension = UserSuspension(
        id: '',
        userId: userId,
        moderatorId: moderatorId,
        type: type,
        status: SuspensionStatus.active,
        suspendedAt: DateTime.now(),
        suspendedUntil: suspendedUntil,
        reason: reason,
        moderatorNotes: moderatorNotes,
        reportId: reportId,
      );

      await _suspensionsCollection.add(suspension.toMap());

      // Update user status in users collection
      await _coreService.firestore.collection('users').doc(userId).update({
        'isSuspended': true,
        'suspendedAt': FieldValue.serverTimestamp(),
        'suspensionReason': reason,
      });

      // Create notification for the suspended user
      await _createSuspensionNotification(userId, suspension);
    } catch (e) {
      debugPrint('Error suspending user: $e');
      rethrow;
    }
  }

  // Lift a suspension
  Future<void> liftSuspension(String userId, String moderatorId) async {
    try {
      // Get active suspensions for this user
      final query = await _suspensionsCollection
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: SuspensionStatus.active.toString())
          .get();

      final batch = _coreService.firestore.batch();
      final suspensions = <UserSuspension>[];
      
      for (final doc in query.docs) {
        batch.update(doc.reference, {
          'status': SuspensionStatus.lifted.toString(),
          'liftedAt': FieldValue.serverTimestamp(),
          'liftedBy': moderatorId,
        });
        
        // Store suspension for notification
        suspensions.add(UserSuspension.fromFirestore(doc));
      }

      await batch.commit();

      // Update user status
      await _coreService.firestore.collection('users').doc(userId).update({
        'isSuspended': false,
        'suspensionLiftedAt': FieldValue.serverTimestamp(),
        'suspensionLiftedBy': moderatorId,
      });

      // Create notification for the user (use the first suspension if available)
      if (suspensions.isNotEmpty) {
        await _createLiftNotification(suspensions.first);
      }
    } catch (e) {
      debugPrint('Error lifting suspension: $e');
      rethrow;
    }
  }

  // Cache for suspension status
  final Map<String, Map<String, dynamic>> _suspensionCache = {};
  static const Duration _cacheTimeout = Duration(minutes: 5);

  // Check if user is currently suspended
  Future<bool> isUserSuspended(String userId) async {
    try {
      // Check cache first
      final cachedData = _suspensionCache[userId];
      if (cachedData != null) {
        final cacheTime = cachedData['timestamp'] as DateTime;
        if (DateTime.now().difference(cacheTime) < _cacheTimeout) {
          return cachedData['isSuspended'] as bool;
        }
      }

      // Check for active suspensions with optimized query
      final query = await _suspensionsCollection
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: SuspensionStatus.active.toString())
          .limit(1) // Only need one active suspension
          .get();

      bool isSuspended = false;
      if (query.docs.isNotEmpty) {
        final suspension = UserSuspension.fromFirestore(query.docs.first);
        isSuspended = suspension.isActive;
      }

      // Cache the result
      _suspensionCache[userId] = {
        'isSuspended': isSuspended,
        'timestamp': DateTime.now(),
      };

      return isSuspended;
    } catch (e) {
      debugPrint('Error checking if user is suspended: $e');
      return false;
    }
  }

  // Get active suspension for a user
  Future<UserSuspension?> getActiveSuspension(String userId) async {
    try {
      final query = await _suspensionsCollection
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: SuspensionStatus.active.toString())
          .orderBy('suspendedAt', descending: true)
          .limit(1)
          .get();

      if (query.docs.isEmpty) return null;

      final suspension = UserSuspension.fromFirestore(query.docs.first);
      return suspension.isActive ? suspension : null;
    } catch (e) {
      debugPrint('Error getting active suspension: $e');
      return null;
    }
  }

  // Get all suspensions for a user
  Stream<List<UserSuspension>> getUserSuspensions(String userId) {
    return _suspensionsCollection
        .where('userId', isEqualTo: userId)
        .orderBy('suspendedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => UserSuspension.fromFirestore(doc))
            .toList());
  }

  // Get all active suspensions (for admin dashboard)
  Stream<List<UserSuspension>> getActiveSuspensions() {
    return _suspensionsCollection
        .where('status', isEqualTo: SuspensionStatus.active.toString())
        .orderBy('suspendedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => UserSuspension.fromFirestore(doc))
            .where((suspension) => suspension.isActive)
            .toList());
  }

  // Auto-expire temporary suspensions
  Future<void> checkAndExpireSuspensions() async {
    try {
      final query = await _suspensionsCollection
          .where('status', isEqualTo: SuspensionStatus.active.toString())
          .get();

      final batch = _coreService.firestore.batch();
      final usersToUpdate = <String>[];

      for (final doc in query.docs) {
        final suspension = UserSuspension.fromFirestore(doc);
        
        if (suspension.isExpired) {
          batch.update(doc.reference, {
            'status': SuspensionStatus.expired.toString(),
            'expiredAt': FieldValue.serverTimestamp(),
          });
          usersToUpdate.add(suspension.userId);
        }
      }

      await batch.commit();

      // Update user status for expired suspensions
      for (final userId in usersToUpdate) {
        final hasActiveSuspension = await isUserSuspended(userId);
        if (!hasActiveSuspension) {
          await _coreService.firestore.collection('users').doc(userId).update({
            'isSuspended': false,
            'suspensionExpiredAt': FieldValue.serverTimestamp(),
          });
        }
      }
    } catch (e) {
      debugPrint('Error checking and expiring suspensions: $e');
    }
  }

  // Create suspension notification
  Future<void> _createSuspensionNotification(String userId, UserSuspension suspension) async {
    try {
      String title, message;
      
      if (suspension.type == SuspensionType.permanent) {
        title = 'Account Banned';
        message = 'Your account has been permanently banned due to community guidelines violations.';
      } else {
        title = 'Account Suspended';
        message = 'Your account has been temporarily suspended due to community guidelines violations.';
        
        if (suspension.suspendedUntil != null) {
          final days = suspension.suspendedUntil!.difference(DateTime.now()).inDays;
          message += ' Your suspension will end in $days days.';
        }
      }

      await _coreService.firestore.collection('notifications').add({
        'userId': userId,
        'type': 'account_suspended',
        'title': title,
        'message': message,
        'data': {
          'suspensionId': suspension.id,
          'reason': suspension.reason,
          'suspendedUntil': suspension.suspendedUntil?.toIso8601String(),
          'type': suspension.type.toString(),
        },
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
        'priority': 'high',
      });
    } catch (e) {
      debugPrint('Error creating suspension notification: $e');
    }
  }

  // Create notification for suspension lift
  Future<void> _createLiftNotification(UserSuspension suspension) async {
    try {
      await _coreService.firestore.collection('notifications').add({
        'userId': suspension.userId,
        'title': 'Account Suspension Lifted',
        'message': 'Your account suspension has been lifted. You can now use the app normally.',
        'type': 'suspension_lifted',
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
        'data': {
          'suspensionId': suspension.id,
          'liftedAt': FieldValue.serverTimestamp(),
        },
      });
    } catch (e) {
      debugPrint('Error creating lift notification: $e');
    }
  }

  /// Dispose of service resources
  void dispose() {
    debugPrint('🔄 Disposing UserSuspensionService resources');
    
    // Clear cache
    _suspensionCache.clear();
    
    debugPrint('✅ UserSuspensionService resources disposed successfully');
  }
} 