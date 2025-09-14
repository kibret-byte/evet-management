import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// A class that handles Firebase exceptions and provides user-friendly error messages
class FirebaseExceptionHandler {
  /// Handles a Firebase exception and returns a user-friendly error message
  static String handleException(dynamic exception, {String? customMessage}) {
    debugPrint('Firebase exception: $exception');

    if (exception is FirebaseAuthException) {
      return _handleAuthException(exception);
    } else if (exception is FirebaseException) {
      return _handleFirebaseException(exception);
    } else {
      return customMessage ?? 'An unexpected error occurred. Please try again.';
    }
  }

  /// Handles a FirebaseAuthException and returns a user-friendly error message
  // static String _handleAuthException(FirebaseAuthException exception) {
  //   switch (exception.code) {
  //     case 'user-not-found':
  //       return 'No user found with this email.';
  //     case 'wrong-password':
  //       return 'Incorrect password. Please try again.';
  //     case 'email-already-in-use':
  //       return 'This email is already registered.';
  //     case 'weak-password':
  //       return 'The password is too weak. Please use a stronger password.';
  //     case 'invalid-email':
  //       return 'The email address is invalid.';
  //     case 'user-disabled':
  //       return 'This account has been disabled.';
  //     case 'too-many-requests':
  //       return 'Too many unsuccessful login attempts. Please try again later.';
  //     case 'operation-not-allowed':
  //       return 'This operation is not allowed.';
  //     case 'invalid-verification-code':
  //       return 'The verification code is invalid.';
  //     case 'invalid-verification-id':
  //       return 'The verification ID is invalid.';
  //     case 'account-exists-with-different-credential':
  //       return 'An account already exists with the same email but different sign-in credentials.';
  //     default:
  //       return 'Authentication error: ${exception.message}';
  //   }
  // }

  /// Handles a FirebaseException and returns a user-friendly error message
  static String _handleFirebaseException(FirebaseException exception) {
    switch (exception.plugin) {
      case 'cloud_firestore':
        return _handleFirestoreException(exception);
      case 'firebase_storage':
        return _handleStorageException(exception);
      case 'firebase_database':
        return _handleDatabaseException(exception);
      default:
        return 'Firebase error: ${exception.message}';
    }
  }

  /// Handles a Firestore exception and returns a user-friendly error message
  static String _handleFirestoreException(FirebaseException exception) {
    switch (exception.code) {
      case 'permission-denied':
        return 'You do not have permission to access this data.';
      case 'not-found':
        return 'The requested document was not found.';
      case 'already-exists':
        return 'The document already exists.';
      case 'failed-precondition':
        return 'Operation failed due to a precondition failure.';
      case 'aborted':
        return 'The operation was aborted.';
      case 'out-of-range':
        return 'The operation was attempted past the valid range.';
      case 'unavailable':
        return 'The service is currently unavailable. Please try again later.';
      case 'data-loss':
        return 'Unrecoverable data loss or corruption.';
      case 'unauthenticated':
        return 'User is not authenticated. Please sign in and try again.';
      default:
        return 'Firestore error: ${exception.message}';
    }
  }

  /// Handles a Storage exception and returns a user-friendly error message
  static String _handleStorageException(FirebaseException exception) {
    switch (exception.code) {
      case 'storage/object-not-found':
        return 'The file does not exist.';
      case 'storage/unauthorized':
        return 'You do not have permission to access this file.';
      case 'storage/canceled':
        return 'The operation was canceled.';
      case 'storage/unknown':
        return 'An unknown error occurred while accessing the file.';
      default:
        return 'Storage error: ${exception.message}';
    }
  }

  /// Handles a Realtime Database exception and returns a user-friendly error message
  static String _handleDatabaseException(FirebaseException exception) {
    switch (exception.code) {
      case 'permission-denied':
        return 'You do not have permission to access this data.';
      case 'disconnected':
        return 'You are disconnected from the database.';
      default:
        return 'Database error: ${exception.message}';
    }
  }
  static String _handleAuthException(FirebaseAuthException exception) {
    // Check for PigeonUserDetails error first
    if (exception.toString().contains('PigeonUserDetails')) {
      return 'Authentication error: There was a problem with the login process. Please try again.';
    }

    switch (exception.code) {
      case 'user-not-found':
        return 'No user found with this email.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'weak-password':
        return 'The password is too weak. Please use a stronger password.';
      case 'invalid-email':
        return 'The email address is invalid.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many unsuccessful login attempts. Please try again later.';
      case 'operation-not-allowed':
        return 'This operation is not allowed.';
      case 'invalid-verification-code':
        return 'The verification code is invalid.';
      case 'invalid-verification-id':
        return 'The verification ID is invalid.';
      case 'account-exists-with-different-credential':
        return 'An account already exists with the same email but different sign-in credentials.';
      default:
        return 'Authentication error: ${exception.message}';
    }
  }
}
