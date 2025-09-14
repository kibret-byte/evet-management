import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// A utility class to check and fix Firebase plugin-related issues.
class FirebaseVersionFix {
  /// Logs basic Firebase information (for debugging purposes)
  static void checkVersions() {
    // Note: Firebase plugin versions are not available at runtime
    debugPrint('Firebase Auth instance: ${FirebaseAuth.instance}');
    debugPrint('Firebase Firestore instance: ${FirebaseFirestore.instance}');
    debugPrint('Firebase App initialized: ${Firebase.apps.isNotEmpty ? "Yes" : "No"}');
  }

  /// Attempts to fix PigeonUserDetails error by initializing a new Firebase app instance
  static Future<void> fixPigeonUserDetailsError() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
        debugPrint('Firebase initialized (default instance)');
      } else {
        final defaultApp = Firebase.app();
        final options = defaultApp.options;

        final reinitName = 'reinit-${DateTime.now().millisecondsSinceEpoch}';

        await Firebase.initializeApp(
          name: reinitName,
          options: options,
        );

        debugPrint('Firebase reinitialized with new app name: $reinitName');
      }
    } catch (e) {
      debugPrint('Error during Firebase reinitialization: $e');
    }
  }

  /// Checks if the user data structure in Firestore is valid
  static Future<bool> validateUserDataStructure(String userId) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(userId).get();

      if (!doc.exists) {
        debugPrint('User document does not exist.');
        return false;
      }

      final data = doc.data();
      if (data == null) {
        debugPrint('User document exists but has no data.');
        return false;
      }

      for (final entry in data.entries) {
        if (entry.value is List) {
          debugPrint('WARNING: Field "${entry.key}" is a List. It may need review.');
        }
      }

      // Optional: Add checks for required fields
      final requiredFields = ['firstName', 'lastName', 'email', 'role'];
      for (final field in requiredFields) {
        if (!data.containsKey(field)) {
          debugPrint('Missing required field: $field');
        }
      }

      return true;
    } catch (e) {
      debugPrint('Error validating user data: $e');
      return false;
    }
  }
}
