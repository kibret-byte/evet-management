import 'package:flutter/material.dart';

class FirebaseErrorHandler {
  // Handles Firestore errors and returns user-friendly messages
  static String handleFirestoreError(dynamic error) {
    final errorString = error.toString().toLowerCase();
    
    if (errorString.contains('failed_precondition') && 
        errorString.contains('requires an index')) {
      return 'This operation requires a database index. Please contact the administrator.';
    } else if (errorString.contains('permission_denied')) {
      return 'You don\'t have permission to perform this action.';
    } else if (errorString.contains('not_found')) {
      return 'The requested document was not found.';
    } else if (errorString.contains('already_exists')) {
      return 'This record already exists.';
    } else if (errorString.contains('resource_exhausted')) {
      return 'You\'ve reached the quota limit. Please try again later.';
    } else if (errorString.contains('cancelled')) {
      return 'The operation was cancelled.';
    } else if (errorString.contains('deadline_exceeded')) {
      return 'The operation timed out. Please check your internet connection.';
    } else if (errorString.contains('unavailable')) {
      return 'The service is currently unavailable. Please try again later.';
    } else if (errorString.contains('unauthenticated')) {
      return 'You need to be logged in to perform this action.';
    } else if (errorString.contains('network')) {
      return 'Network error. Please check your internet connection.';
    }
    
    // Default error message
    return 'An error occurred. Please try again later.';
  }

  // Handles Firebase Auth errors and returns user-friendly messages
  static String handleAuthError(dynamic error) {
    final errorString = error.toString().toLowerCase();
    
    if (errorString.contains('user-not-found')) {
      return 'No user found with this email.';
    } else if (errorString.contains('wrong-password')) {
      return 'Incorrect password.';
    } else if (errorString.contains('weak-password')) {
      return 'The password is too weak.';
    } else if (errorString.contains('email-already-in-use')) {
      return 'This email is already registered.';
    } else if (errorString.contains('invalid-email')) {
      return 'The email address is invalid.';
    } else if (errorString.contains('operation-not-allowed')) {
      return 'This sign-in method is not enabled.';
    } else if (errorString.contains('too-many-requests')) {
      return 'Too many unsuccessful login attempts. Please try again later.';
    } else if (errorString.contains('network')) {
      return 'Network error. Please check your internet connection.';
    }
    
    // Default error message
    return 'An authentication error occurred. Please try again.';
  }

  // Shows a snackbar with the error message
  static void showErrorSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'Dismiss',
          textColor: Colors.white,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }
}
