import 'package:final_event/features/auth/services/firebase_service.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:final_event/constants/app_constants.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';

import '../models/user_role.dart';
import '../utils/app_disposal_manager.dart';

class AuthProviderAuth with ChangeNotifier, ProviderDisposableMixin {
  final FirebaseService _firebaseService = FirebaseService();
  User? _user;
  UserRole? _userRole;
  bool _isLoading = false;
  String? _error;
  bool _isInitialized = false;

  User? get user => _user;

  UserRole? get userRole => _userRole;

  bool get isLoading => _isLoading;

  bool get isAuthenticated => _user != null;

  User? get currentUser => _user;

  String? get error => _error;

  bool get isInitialized => _isInitialized;

  bool get isCurrentUserActive => _user != null && _userRole != null;

  /// Helper methods for user role checks
  ///
  /// These getters provide convenient access to user role information
  /// without needing to check the role enum directly.

  /// Returns true if the current user has admin role
  bool get isAdmin => _userRole == UserRole.admin;

  /// Returns true if the current user has service provider role
  bool get isServiceProvider => _userRole == UserRole.serviceProvider;

  /// Returns true if the current user has client role
  bool get isClient => _userRole == UserRole.client;

  /// Returns the current user role with a safe default
  ///
  /// If the user role is null, returns UserRole.client as the default.
  /// This is useful when you need a guaranteed non-null value.
  UserRole get safeUserRole => _userRole ?? UserRole.client;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  AuthProviderAuth() {
    _initialize();
    _startPeriodicSuspensionCheck();
  }

  Future<void> _initialize() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _firebaseService.initialize();
      _firebaseService.auth.authStateChanges().listen(_onAuthStateChanged);
      _isInitialized = true;
      debugPrint('AuthProvider initialized successfully');
    } catch (e) {
      _error = 'Failed to initialize Firebase: $e';
      debugPrint('Error initializing AuthProvider: $e');
      _isInitialized = false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _clearError() {
    _error = null;
    notifyListeners();
  }

  Future<void> _onAuthStateChanged(User? user) async {
    debugPrint('Auth state changed: ${user?.uid ?? 'null'}');

    if (user != null) {
      _user = user;
      try {
        // Check if user is still active
        final isActive = await isUserActive(user.uid);
        if (!isActive) {
          // User has been deactivated, sign them out
          await signOut();
          _error =
              'Your account has been deactivated. Please contact administrator.';
          notifyListeners();
          return;
        }

        // Check if user is suspended
        final isSuspended = await _checkSuspensionStatus(user.uid);
        if (isSuspended) {
          // Automatically sign out suspended user
          await signOut();
          _error = 'Your account has been suspended. Please contact support.';
          notifyListeners();
          return;
        }

        await _fetchUserRole();
        // Preload subscription data to reduce delays in PremiumFeatureWidget
        _preloadSubscriptionData(user.uid);

        // Start real-time suspension trigger listener for this user
        _startSuspensionTriggerListener();
      } catch (e) {
        debugPrint('Error in auth state change for user: $e');
        _error = 'Error processing user data';
      }
    } else {
      // User is null (logged out)
      debugPrint('User logged out, clearing user data');
      _user = null;
      _userRole = null;
      _error = null; // Clear any previous errors
    }

    notifyListeners();
  }

  // Cache for suspension status to reduce database calls
  final Map<String, Map<String, dynamic>> _suspensionCache = {};
  static const Duration _suspensionCacheTimeout = Duration(minutes: 2);

  // Check if user is suspended and handle automatic logout
  Future<bool> _checkSuspensionStatus(String userId) async {
    try {
      // Check cache first
      final cachedData = _suspensionCache[userId];
      if (cachedData != null) {
        final cacheTime = cachedData['timestamp'] as DateTime;
        if (DateTime.now().difference(cacheTime) < _suspensionCacheTimeout) {
          return cachedData['isSuspended'] as bool;
        }
      }

      final userDoc = await _firebaseService.firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .get();

      if (!userDoc.exists) return false;

      final userData = userDoc.data() as Map<String, dynamic>;
      final isSuspended = userData['isSuspended'] ?? false;

      if (!isSuspended) {
        // Cache non-suspended status
        _suspensionCache[userId] = {
          'isSuspended': false,
          'timestamp': DateTime.now(),
        };
        return false;
      }

      // Check if temporary suspension has expired
      final suspensionType = userData['suspensionType'];
      if (suspensionType == 'temporary') {
        final suspendedUntil = userData['suspendedUntil'] as Timestamp?;
        if (suspendedUntil != null &&
            DateTime.now().isAfter(suspendedUntil.toDate())) {
          // Auto-expire the suspension
          await _firebaseService.firestore
              .collection(AppConstants.usersCollection)
              .doc(userId)
              .update({
            'isSuspended': false,
            'suspensionExpiredAt': FieldValue.serverTimestamp(),
          });

          // Update cache
          _suspensionCache[userId] = {
            'isSuspended': false,
            'timestamp': DateTime.now(),
          };
          return false;
        }
      }

      // Cache suspended status
      _suspensionCache[userId] = {
        'isSuspended': true,
        'timestamp': DateTime.now(),
      };

      return isSuspended;
    } catch (e) {
      debugPrint('Error checking suspension status: $e');
      return false;
    }
  }

  // Handle immediate suspension logout (called from notifications)
  Future<void> handleSuspensionLogout() async {
    if (_user != null) {
      debugPrint('Handling suspension logout for user: ${_user!.uid}');
      await signOut();
      _error = 'Your account has been suspended. Please contact support.';
      notifyListeners();
    }
  }

  // Clean up suspension monitoring resources
  void _cleanupSuspensionMonitoring() {
    _suspensionCheckTimer?.cancel();
    _suspensionCheckTimer = null;
    _suspensionTriggerSubscription?.cancel();
    _suspensionTriggerSubscription = null;
    _lastSuspensionCheck = null;
    _suspensionCache.clear(); // Clear cache
  }

  /// Dispose of all resources when the provider is no longer needed
  @override
  void dispose() {
    debugPrint('🔄 Disposing AuthProvider resources');

    // Clean up suspension monitoring
    _cleanupSuspensionMonitoring();

    // Dispose of all registered resources
    disposeAppResources();

    // Cancel any ongoing operations
    _isLoading = false;

    // Clear user data
    _user = null;
    _userRole = null;
    _error = null;
    _isInitialized = false;

    // Clear cache
    _suspensionCache.clear();

    debugPrint('✅ AuthProvider resources disposed successfully');
    super.dispose();
  }

  Timer? _suspensionCheckTimer;
  StreamSubscription? _suspensionTriggerSubscription;
  DateTime? _lastSuspensionCheck;
  static const Duration _suspensionCheckInterval =
      Duration(minutes: 5); // Reduced frequency

  // Start periodic suspension check for already logged-in users
  void _startPeriodicSuspensionCheck() {
    // Cancel existing timer if any
    _suspensionCheckTimer?.cancel();

    // Check every 5 minutes for suspension status (optimized frequency)
    _suspensionCheckTimer =
        Timer.periodic(_suspensionCheckInterval, (timer) async {
      if (_user != null && _isInitialized) {
        try {
          // Skip if we checked recently (within 1 minute)
          if (_lastSuspensionCheck != null &&
              DateTime.now().difference(_lastSuspensionCheck!) <
                  const Duration(minutes: 1)) {
            return;
          }

          _lastSuspensionCheck = DateTime.now();
          final isSuspended = await _checkSuspensionStatus(_user!.uid);
          if (isSuspended) {
            debugPrint(
                'User ${_user!.uid} is suspended, logging out automatically');
            await signOut();
            _error = 'Your account has been suspended. Please contact support.';
            notifyListeners();
            timer.cancel(); // Stop checking after logout
          }
        } catch (e) {
          debugPrint('Error in periodic suspension check: $e');
        }
      }
    });

    // Register timer for automatic disposal
    registerTimer(_suspensionCheckTimer!);

    // Start real-time suspension trigger listener
    _startSuspensionTriggerListener();
  }

  // Listen for real-time suspension triggers
  void _startSuspensionTriggerListener() {
    // Cancel existing subscription if any
    _suspensionTriggerSubscription?.cancel();

    if (_user != null) {
      _suspensionTriggerSubscription = _firebaseService.firestore
          .collection('user_suspension_triggers')
          .where('userId', isEqualTo: _user!.uid)
          .where('processed', isEqualTo: false)
          .snapshots()
          .listen((snapshot) async {
        for (final doc in snapshot.docs) {
          final data = doc.data();
          if (data['action'] == 'logout') {
            debugPrint('Received suspension trigger for user: ${_user!.uid}');

            // Mark trigger as processed
            await doc.reference.update({'processed': true});

            // Handle immediate logout
            await handleSuspensionLogout();
          }
        }
      });

      // Register subscription for automatic disposal
      registerSubscription(_suspensionTriggerSubscription!);
    }
  }

  /// Preload subscription data in background
  void _preloadSubscriptionData(String userId) {
    // Start preloading without blocking the UI
    Future.microtask(() async {
      try {
        // Import and use AccessControlProvider to preload data
        // This will be handled by the main app's provider setup
        debugPrint('🔄 Preloading subscription data for user: $userId');
      } catch (e) {
        debugPrint('❌ Error preloading subscription data: $e');
      }
    });
  }

  Future<void> _fetchUserRole() async {
    if (_user == null) return;

    try {
      final doc = await _firebaseService.firestore
          .collection(AppConstants.usersCollection)
          .doc(_user!.uid)
          .get();

      if (doc.exists) {
        final role = doc.data()?['role'] as String?;
        _userRole = UserRole.values.firstWhere(
          (e) => e.toString() == 'UserRole.$role',
          orElse: () => UserRole.serviceProvider,
        );
      }
    } catch (e) {
      debugPrint('Error fetching user role: $e');
      _error = 'Failed to fetch user role';
    }
    notifyListeners();
  }

  Future<void> signInWithEmailAndPassword(String email, String password) async {
    _isLoading = true;
    _clearError();
    notifyListeners();

    try {
      // Sign in with email and password
      final userCredential = await _firebaseService.signInWithEmailAndPassword(
        email,
        password,
      );
      _user = userCredential.user;

      // Check if user is active before proceeding
      if (_user != null) {
        final doc = await _firebaseService.firestore
            .collection(AppConstants.usersCollection)
            .doc(_user!.uid)
            .get();

        if (doc.exists) {
          final userData = doc.data()!;
          final isActive = userData['isActive'] ?? true;

          // If user is deactivated, sign them out and throw an error
          if (!isActive) {
            await _firebaseService.signOut();
            _user = null;
            _userRole = null;
            throw Exception(
                'Account deactivated. Please contact administrator.');
          }

          final roleStr = userData['role'] as String?;
          if (roleStr != null) {
            _userRole = UserRole.values.firstWhere(
              (role) => role.toString().split('.').last == roleStr,
              orElse: () => UserRole
                  .serviceProvider, // Default to artist if role is invalid
            );
            debugPrint('User role fetched: $_userRole');
          } else {
            debugPrint('No role found in user document');
            _userRole = UserRole.serviceProvider; // Default role
          }
        } else {
          debugPrint('User document not found');
          _userRole = UserRole.serviceProvider; // Default role
        }
      }
    } catch (e) {
      _error = e.toString();
      debugPrint('Sign in error: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<UserCredential> registerWithEmailAndPassword(
    String email,
    String password,
    String firstName,
    String lastName,
    UserRole role,
    String phoneNumber,
  ) async {
    _isLoading = true;
    _clearError();
    notifyListeners();

    try {
      debugPrint('Starting user registration process');

      // Step 1: Create the Firebase Auth user
      final userCredential =
          await _firebaseService.createUserWithEmailAndPassword(
        email.trim(),
        password,
      );

      final user = userCredential.user;
      if (user == null) {
        throw Exception('Failed to create user account');
      }

      debugPrint('Firebase Auth user created with UID: ${user.uid}');

      // Step 2: Set up the user's display name
      await user.updateDisplayName('$firstName $lastName');

      // Step 3: Calculate trial dates
      final now = DateTime.now();
      final trialEndDate = now.add(const Duration(days: 14));

      // Step 4: Create the user document in Firestore
      await _createUserDocument(
        uid: user.uid,
        email: email,
        firstName: firstName,
        lastName: lastName,
        role: role,
        phoneNumber: phoneNumber,
      );

      // Step 5: Create the profile document with trial information
      await _createProfileDocument(
          uid: user.uid,
          email: email,
          firstName: firstName,
          lastName: lastName,
          trialStartDate: now,
          trialEndDate: trialEndDate,
          phoneNumber: phoneNumber);

      // Step 6: Create subscription document with trial status
      await _createSubscriptionDocument(
        uid: user.uid,
        trialStartDate: now,
        trialEndDate: trialEndDate,
      );

      debugPrint('User registration completed successfully');
      return userCredential;
    } catch (e) {
      _error = e.toString();
      debugPrint('Registration error: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    try {
      _isLoading = true;
      _clearError();
      notifyListeners();

      // Clean up suspension monitoring before signing out
      _cleanupSuspensionMonitoring();

      await _firebaseService.signOut();
      _user = null;
      _userRole = null;
    } catch (e) {
      _error = e.toString();
      debugPrint('Sign out error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> resetPassword(String email) async {
    try {
      debugPrint('AuthProvider: Starting password reset for email: $email');
      _isLoading = true;
      _clearError();
      notifyListeners();

      await _firebaseService.resetPassword(email);
      debugPrint('AuthProvider: Password reset completed successfully');
    } catch (e) {
      _error = e.toString();
      debugPrint('AuthProvider: Reset password error: $e');
      rethrow; // Re-throw the error so it can be caught by the calling code
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updatePassword(String newPassword) async {
    try {
      _isLoading = true;
      _clearError();
      notifyListeners();

      await _firebaseService.updatePassword(newPassword);
    } catch (e) {
      _error = e.toString();
      debugPrint('Update password error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> sendOTP(String email) async {
    if (!_isInitialized) {
      await _initialize();
      if (!_isInitialized) {
        _error = 'Firebase not initialized. Please try again.';
        notifyListeners();
        return;
      }
    }

    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _firebaseService.sendOTP(email);
    } catch (e) {
      _error = e.toString();
      debugPrint('Send OTP error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> verifyOTP(String email, String otp) async {
    try {
      _isLoading = true;
      _clearError();
      notifyListeners();

      final userCredential = await _firebaseService.verifyOTP(email, otp);
      _user = userCredential.user;
    } catch (e) {
      _error = e.toString();
      debugPrint('Verify OTP error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteAccount() async {
    try {
      _isLoading = true;
      _clearError();
      notifyListeners();

      if (_user == null) throw Exception('No user logged in');

      // Delete user data from Firestore
      await _firebaseService.firestore
          .collection(AppConstants.usersCollection)
          .doc(_user!.uid)
          .delete();

      // Delete the Firebase Auth user
      await _user!.delete();

      // Clear local user data
      _user = null;
      _userRole = null;
    } catch (e) {
      _error = e.toString();
      debugPrint('Delete account error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Profile Methods
  Future<void> updateUserPhoneNumber(String userId, String phoneNumber) async {
    try {
      _isLoading = true;
      _clearError();
      notifyListeners();

      await _firebaseService.firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .update({
        'phoneNumber': phoneNumber,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      _error = e.toString();
      debugPrint('Update phone number error: $e');
      throw Exception('Failed to update phone number: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Create the profile document in Firestore with trial information
  Future<void> _createProfileDocument({
    required String uid,
    required String email,
    required String firstName,
    required String lastName,
    required DateTime trialStartDate,
    required DateTime trialEndDate,
    required String phoneNumber,
  }) async {
    try {
      await _firestore
          .collection(AppConstants.artistProfilesCollection)
          .doc(uid)
          .set({
        'email': email,
        'firstName': firstName,
        'lastName': lastName,
        'displayName': '$firstName $lastName',
        'phoneNumber': phoneNumber,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),

      });

      debugPrint(
          'Profile document created in Firestore with trial information');
    } catch (e) {
      debugPrint('Error creating profile document: $e');
      rethrow;
    }
  }

  // Create the subscription document in Firestore
  Future<void> _createSubscriptionDocument({
    required String uid,
    required DateTime trialStartDate,
    required DateTime trialEndDate,
  }) async {
    try {
      await _firestore
          .collection(AppConstants.subscriptionsCollection)
          .doc(uid)
          .set({
        'userId': uid,
        'subscriptionStatus': 'trial',
        'trialStartDate': Timestamp.fromDate(trialStartDate),
        'trialEndDate': Timestamp.fromDate(trialEndDate),
        'plan': 'free',
        'features': {
          'maxEvents': 3,
          'maxMessages': 5,
          'maxArtistsContacted': 3,
        },
        'paymentMethod': null,
        'lastPaymentDate': null,
        'nextBillingDate': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      debugPrint('Subscription document created in Firestore');
    } catch (e) {
      debugPrint('Error creating subscription document: $e');
      rethrow;
    }
  }

  // Check if a user's trial has expired
  Future<bool> hasTrialExpired(String userId) async {
    try {
      final doc = await _firestore
          .collection(AppConstants.artistProfilesCollection)
          .doc(userId)
          .get();

      if (!doc.exists) {
        return true; // If no profile exists, consider trial expired
      }

      final data = doc.data();
      if (data == null || !data.containsKey('trial')) {
        return true; // If no trial data, consider trial expired
      }

      final trial = data['trial'] as Map<String, dynamic>;
      final trialEndDate = (trial['trialEndDate'] as Timestamp).toDate();

      return DateTime.now().isAfter(trialEndDate);
    } catch (e) {
      debugPrint('Error checking trial expiration: $e');
      return true; // On error, assume trial expired
    }
  }

  // Check if a user has reached their trial limits
  Future<Map<String, bool>> checkTrialLimits(String userId) async {
    try {
      final doc = await _firestore
          .collection(AppConstants.artistProfilesCollection)
          .doc(userId)
          .get();

      if (!doc.exists) {
        return {
          'eventsLimitReached': true,
          'messagesLimitReached': true,
          'artistsLimitReached': true,
        };
      }

      final data = doc.data();
      if (data == null || !data.containsKey('trial')) {
        return {
          'eventsLimitReached': true,
          'messagesLimitReached': true,
          'artistsLimitReached': true,
        };
      }

      final trial = data['trial'] as Map<String, dynamic>;

      return {
        'eventsLimitReached':
            (trial['eventsCreated'] ?? 0) >= (trial['maxEvents'] ?? 3),
        'messagesLimitReached':
            (trial['messagesSent'] ?? 0) >= (trial['maxMessages'] ?? 5),
        'artistsLimitReached': (trial['artistsContacted'] ?? 0) >=
            (trial['maxArtistsContacted'] ?? 3),
      };
    } catch (e) {
      debugPrint('Error checking trial limits: $e');
      return {
        'eventsLimitReached': true,
        'messagesLimitReached': true,
        'artistsLimitReached': true,
      };
    }
  }

  // Increment a trial usage counter
  Future<bool> incrementTrialUsage(String userId, String counterName) async {
    try {
      // First check if trial is still active
      final isExpired = await hasTrialExpired(userId);
      if (isExpired) {
        return false;
      }

      // Get the current profile document
      final docRef = _firestore
          .collection(AppConstants.artistProfilesCollection)
          .doc(userId);
      final doc = await docRef.get();

      if (!doc.exists) {
        return false;
      }

      // Update the counter in a transaction to ensure accuracy
      return _firestore.runTransaction<bool>((transaction) async {
        final freshDoc = await transaction.get(docRef);
        final data = freshDoc.data();

        if (data == null || !data.containsKey('trial')) {
          return false;
        }

        final trial = data['trial'] as Map<String, dynamic>;
        final currentCount = trial[counterName] ?? 0;
        final maxCount = trial[
                'max${counterName.substring(0, 1).toUpperCase()}${counterName.substring(1)}'] ??
            0;

        if (currentCount >= maxCount) {
          return false; // Limit already reached
        }

        // Increment the counter
        transaction.update(docRef, {
          'trial.$counterName': currentCount + 1,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        return true;
      });
    } catch (e) {
      debugPrint('Error incrementing trial usage: $e');
      return false;
    }
  }

  // Activate a subscription after payment
  Future<void> activateSubscription(
      String userId, String plan, Map<String, dynamic> features) async {
    try {
      final now = DateTime.now();
      final nextBillingDate = now.add(const Duration(days: 30));

      // Update subscription document
      await _firestore
          .collection(AppConstants.subscriptionsCollection)
          .doc(userId)
          .update({
        'subscriptionStatus': 'active',
        'plan': plan,
        'features': features,
        'lastPaymentDate': Timestamp.fromDate(now),
        'nextBillingDate': Timestamp.fromDate(nextBillingDate),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Update profile document to remove trial limitations
      await _firestore
          .collection(AppConstants.artistProfilesCollection)
          .doc(userId)
          .update({
        'trial.isTrialActive': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      debugPrint('Subscription activated for user: $userId');
    } catch (e) {
      debugPrint('Error activating subscription: $e');
      rethrow;
    }
  }

  // Create the user document in Firestore
  Future<void> _createUserDocument({
    required String uid,
    required String email,
    required String firstName,
    required String lastName,
    required UserRole role,
    String? phoneNumber,
  }) async {
    try {
      await _firestore.collection(AppConstants.usersCollection).doc(uid).set({
        'email': email,
        'firstName': firstName,
        'lastName': lastName,
        'displayName': '$firstName $lastName',
        'role': role.value,
        'phoneNumber': phoneNumber,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'isActive': true,
      });

      debugPrint('User document created in Firestore');
    } catch (e) {
      debugPrint('Error creating user document: $e');
      rethrow;
    }
  }

  // Check if user is active (for use in other parts of the app)
  Future<bool> isUserActive(String userId) async {
    try {
      final doc = await _firebaseService.firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .get();

      if (doc.exists) {
        return doc.data()?['isActive'] ?? true;
      }
      return true; // Default to active if document doesn't exist
    } catch (e) {
      debugPrint('Error checking user status: $e');
      return true; // Default to active on error
    }
  }
}
