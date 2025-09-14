import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import 'firebase_core_service.dart';
import 'firebase_exception_handler.dart';

/// A service that handles Firebase Authentication operations
class FirebaseAuthService {
  // final FirebaseCoreService _coreService;
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  String? _verificationId;

  // Stream controller for auth state
  final StreamController<User?> _userStreamController = StreamController<User?>.broadcast();

  // Expose a stream of the current user
  Stream<User?> get userStream => _userStreamController.stream;

  FirebaseAuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance {
    _auth.authStateChanges().listen((user) {
      _userStreamController.add(user);
    });
  }




  /// Returns the current user or null if no user is signed in
  User? get currentUser => _auth.currentUser;

  /// Returns a stream of auth state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Signs in a user with email and password
  Future<UserCredential> signInWithEmailAndPassword(String email, String password) async {
    try {
      debugPrint('############### Starting signInWithEmailAndPassword');

      // Trim and validate inputs
      final trimmedEmail = email.trim();
      debugPrint('############### Trimmed email: $trimmedEmail');

      if (trimmedEmail.isEmpty) {
        debugPrint('############### Email is empty. Throwing exception.');
        throw FirebaseAuthException(
          code: 'invalid-email',
          message: 'Email cannot be empty',
        );
      }

      if (password.isEmpty) {
        debugPrint(' ############### Password is empty. Throwing exception.');
        throw FirebaseAuthException(
          code: 'invalid-password',
          message: 'Password cannot be empty',
        );
      }

      // Measure login performance
      debugPrint('############### Starting login stopwatch');
      final stopwatch = Stopwatch()..start();

      debugPrint('############### Attempting to sign in with FirebaseAuth');
      debugPrint('############### ${await _auth.signInWithEmailAndPassword(
        email: trimmedEmail,
        password: password,
      )} to sign in with FirebaseAuth');
      final credential = await _auth.signInWithEmailAndPassword(
        email: trimmedEmail,
        password: password,
      );

      stopwatch.stop();
      debugPrint('############### Login completed in ${stopwatch.elapsedMilliseconds}ms');

      return credential;
    } catch (e,stackTrace) {
      debugPrint(' ############### Caught exception during sign in: $e');
      debugPrint('[REGISTER] 📌 Stack trace: $stackTrace');

      // Handle the specific PigeonUserDetails error
      if (e.toString().contains('PigeonUserDetails')) {
        debugPrint(' ############### Caught PigeonUserDetails error: $e');

        // Try to recover by getting the current user directly
        final user = _auth.currentUser;
        if (user != null) {
          debugPrint('############### User is already signed in: ${user.uid}');
          debugPrint(' ############### Returning currentUser info only; no credential available.');
          throw FirebaseAuthException(
            code: 'invalid-credential',
            message: 'Login failed but a user is already signed in.',
          );
        } else {
          debugPrint('############### No current user found even after PigeonUserDetails error.');
        }
      }

      // Use the exception handler to get a user-friendly message
      final errorMessage = FirebaseExceptionHandler.handleException(e);
      debugPrint('Sign in error: $errorMessage');
      rethrow;
    }
  }

  /// Creates a new user with email and password
  Future<UserCredential> createUserWithEmailAndPassword(String email, String password) async {
    try {
      return await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } catch (e) {
      debugPrint('Create user error: $e');
      rethrow;
    }
  }

  /// Registers a new user with email, password, and additional user data
  // Future<UserCredential> registerWithEmailAndPassword({
  //   required String email,
  //   required String password,
  //   required String firstName,
  //   required String lastName,
  //   required String role,
  //   Map<String, dynamic>? additionalData,
  // }) async {
  //   try {
  //     // Create the user account
  //     final userCredential = await _auth.createUserWithEmailAndPassword(
  //       email: email.trim(),
  //       password: password,
  //     );
  //
  //     // Create the user profile in Firestore
  //     await _firestore.collection('users').doc(userCredential.user!.uid).set({
  //       'firstName': firstName,
  //       'lastName': lastName,
  //       'email': email.trim(),
  //       'role': role,
  //       'createdAt': FieldValue.serverTimestamp(),
  //       'updatedAt': FieldValue.serverTimestamp(),
  //       ...?additionalData,
  //     });
  //
  //     // Update display name
  //     await userCredential.user?.updateDisplayName('$firstName $lastName');
  //
  //     return userCredential;
  //   } catch (e) {
  //     debugPrint('Register user error: $e');
  //     rethrow;
  //   }
  // }
  Future<UserCredential> registerWithEmailAndPassword({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String role,
    Map<String, dynamic>? additionalData,
  }) async {
    debugPrint('[REGISTER] 📩 Starting user registration');
    debugPrint('[REGISTER] 👉 Email: $email');
    debugPrint('[REGISTER] 👉 First Name: $firstName');
    debugPrint('[REGISTER] 👉 Last Name: $lastName');
    debugPrint('[REGISTER] 👉 Role: $role');
    debugPrint('[REGISTER] 👉 Additional Data: ${additionalData ?? 'None'}');

    try {
      // Step 1: Create the user account
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      debugPrint('[REGISTER] ✅ FirebaseAuth: User created with UID: ${userCredential.user?.uid}');

      // Step 2: Save user profile in Firestore
      final userProfileData = {
        'firstName': firstName,
        'lastName': lastName,
        'email': email.trim(),
        'role': role,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        ...?additionalData,
      };

      await _firestore.collection('users').doc(userCredential.user!.uid).set(userProfileData);
      debugPrint('[REGISTER] ✅ Firestore: User profile created for UID: ${userCredential.user?.uid}');
      debugPrint('[REGISTER] 📝 Profile Data: $userProfileData');

      // Step 3: Update FirebaseAuth display name
      await userCredential.user?.updateDisplayName('$firstName $lastName');
      debugPrint('[REGISTER] ✅ FirebaseAuth: Display name updated to: ${userCredential.user?.displayName}');

      debugPrint('[REGISTER] 🎉 User registration completed successfully');
      return userCredential;
    } catch (e, stackTrace) {
      debugPrint('[REGISTER] ❌ Error during registration: $e');
      debugPrint('[REGISTER] 📌 Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Signs out the current user
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      debugPrint('Sign out error: $e');
      rethrow;
    }
  }

  /// Sends a password reset email to the specified email address
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } catch (e) {
      debugPrint('Reset password error: $e');
      rethrow;
    }
  }

  /// Updates the password of the current user
  Future<void> updatePassword(String newPassword) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw FirebaseAuthException(
          code: 'user-not-found',
          message: 'No user is currently signed in.',
        );
      }
      await user.updatePassword(newPassword);
    } catch (e) {
      debugPrint('Update password error: $e');
      rethrow;
    }
  }

  /// Sends an OTP to the specified phone number
  Future<void> sendOTP(String phoneNumber) async {
    try {
      // Ensure phone number starts with +
      if (!phoneNumber.startsWith('+')) {
        phoneNumber = '+$phoneNumber';
      }

      debugPrint('Attempting to send OTP to: $phoneNumber');

      Completer<void> verificationCompleter = Completer<void>();

      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        timeout: const Duration(seconds: 60), // Reduced from 120 to 60 seconds
        verificationCompleted: (PhoneAuthCredential credential) async {
          debugPrint('Auto verification completed');
          try {
            await _auth.signInWithCredential(credential);
            if (!verificationCompleter.isCompleted) {
              verificationCompleter.complete();
            }
          } catch (e) {
            debugPrint('Error in auto sign-in: $e');
            if (!verificationCompleter.isCompleted) {
              verificationCompleter.completeError(e);
            }
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          debugPrint('Verification failed with code: ${e.code}');
          debugPrint('Error details: ${e.message}');
          if (!verificationCompleter.isCompleted) {
            verificationCompleter.completeError(e);
          }
        },
        codeSent: (String verificationId, int? resendToken) {
          debugPrint('SMS code has been sent successfully');
          _verificationId = verificationId;
          if (!verificationCompleter.isCompleted) {
            verificationCompleter.complete();
          }
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          debugPrint('Auto retrieval timeout');
          _verificationId = verificationId;
        },
      );

      await verificationCompleter.future;
      debugPrint('OTP verification process completed');
    } catch (e) {
      debugPrint('Send OTP error: $e');
      rethrow;
    }
  }

  /// Verifies an OTP and signs in the user
  Future<UserCredential> verifyOTP(String otp) async {
    try {
      if (_verificationId == null) {
        throw FirebaseAuthException(
          code: 'invalid-verification-id',
          message: 'No verification ID. Call sendOTP first.',
        );
      }

      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: otp,
      );

      return await _auth.signInWithCredential(credential);
    } catch (e) {
      debugPrint('Verify OTP error: $e');
      rethrow;
    }
  }

  /// Reauthenticates the current user with their password
  Future<UserCredential> reauthenticateWithPassword(String password) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw FirebaseAuthException(
          code: 'user-not-found',
          message: 'No user is currently signed in.',
        );
      }

      if (user.email == null) {
        throw FirebaseAuthException(
          code: 'invalid-email',
          message: 'Current user has no email address.',
        );
      }

      AuthCredential credential = EmailAuthProvider.credential(
        email: user.email!,
        password: password,
      );

      return await user.reauthenticateWithCredential(credential);
    } catch (e) {
      debugPrint('Reauthenticate error: $e');
      rethrow;
    }
  }

  /// Deletes the current user's account
  Future<void> deleteAccount() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw FirebaseAuthException(
          code: 'user-not-found',
          message: 'No user is currently signed in.',
        );
      }

      // Delete user data from Firestore first
      try {
        await _firestore.collection('users').doc(user.uid).delete();
      } catch (e) {
        debugPrint('Warning: Could not delete user data: $e');
        // Continue with account deletion even if Firestore deletion fails
      }

      await user.delete();
    } catch (e) {
      debugPrint('Delete account error: $e');
      rethrow;
    }
  }

  /// Fetch user role from Firestore
  Future<String?> fetchUserRole(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      return doc.data()?['role'] as String?;
    } catch (e) {
      debugPrint('Error fetching user role: $e');
      return null;
    }
  }

  /// Dispose resources
  void dispose() {
    _userStreamController.close();
  }
}
