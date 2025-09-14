import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
// import 'package:final_event/models/user_details.dart';

import '../constants/app_constants.dart';
import '../models/artist_profile.dart';
import '../models/user_detail.dart';
import '../utils/print_cleanup.dart';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  // Load profile by user ID
  Future<ArtistProfile?> loadProfile(String userId) async {
    try {
      final doc = await  _firestore.collection(AppConstants.artistProfilesCollection).doc(userId).get();
      if (!doc.exists) return null;

      return ArtistProfile.fromMap(doc.data() as Map<String, dynamic>);
    } catch (e) {
      debugPrint('Error loading artist profile: $e');
      rethrow;
    }
  }
  // Get user details by ID
  Future<UserDetails?> getUserDetails(String userId) async {
    try {
      final docSnapshot = await _firestore.collection('users').doc(userId).get();

      if (!docSnapshot.exists) {
        return null;
      }

      return UserDetails.fromFirestore(docSnapshot);
    } catch (e) {
      PrintCleanup.logError('Getting user details', e);
      return null;
    }
  }

  // Update user details
  Future<bool> updateUserDetails(String userId, Map<String, dynamic> data) async {
    try {
      // Add updated timestamp
      data['updatedAt'] = FieldValue.serverTimestamp();

      await _firestore.collection('users').doc(userId).update(data);
      return true;
    } catch (e) {
      PrintCleanup.logError('Updating user details', e);
      return false;
    }
  }

  // Get user by email
  Future<UserDetails?> getUserByEmail(String email) async {
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        return null;
      }

      return UserDetails.fromFirestore(querySnapshot.docs.first);
    } catch (e) {
      PrintCleanup.logError('Getting user by email', e);
      return null;
    }
  }

  // Safe method to fetch user data with error handling
  Future<UserDetails?> safeGetUserDetails(String userId) async {
    try {
      final docSnapshot = await _firestore.collection('users').doc(userId).get();

      if (!docSnapshot.exists) {
        return null;
      }

      // Use the safe conversion method
      return UserDetails.fromDynamic(docSnapshot);
    } catch (e) {
      PrintCleanup.logError('Safe get user details', e);
      return null;
    }
  }
}
