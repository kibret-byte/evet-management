import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:final_event/constants/app_constants.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';


import '../../../firebase_options.dart';

class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();
  factory FirebaseService() => _instance;
  FirebaseService._internal();

  FirebaseDatabase? _database;
  FirebaseAuth? _auth;
  FirebaseFirestore? _firestore;
  bool _isInitialized = false;
  String? _verificationId;

  FirebaseAuth get auth {
    if (!_isInitialized) {
      throw Exception('Firebase not initialized. Call initialize() first.');
    }
    if (_auth == null) throw Exception('Firebase Auth not initialized');
    return _auth!;
  }

  FirebaseFirestore get firestore {
    if (!_isInitialized) {
      throw Exception('Firebase not initialized. Call initialize() first.');
    }
    if (_firestore == null) {
      throw Exception('Firebase Firestore not initialized');
    }
    return _firestore!;
  }

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _database = FirebaseDatabase.instance;
      _auth = FirebaseAuth.instance;
      _firestore = FirebaseFirestore.instance;
      _isInitialized = true;
      debugPrint('Firebase initialized successfully');
    } catch (e) {
      debugPrint('Error initializing Firebase: $e');
      throw Exception('Failed to initialize Firebase: $e');
    }
  }

  // Realtime Database Methods
  DatabaseReference get databaseRef {
    if (_database == null) throw Exception('Firebase Database not initialized');
    return _database!.ref();
  }

  Future<void> setData(String path, dynamic data) async {
    await databaseRef.child(path).set(data);
  }

  Future<dynamic> getData(String path) async {
    final snapshot = await databaseRef.child(path).get();
    return snapshot.value;
  }

  Stream<DatabaseEvent> streamData(String path) {
    return databaseRef.child(path).onValue;
  }

  // Authentication Methods
  Future<UserCredential> signInWithEmailAndPassword(
      String email, String password) async {
    if (_auth == null) throw Exception('Firebase Auth not initialized');
    return await _auth!
        .signInWithEmailAndPassword(email: email, password: password);
  }

  Future<UserCredential> createUserWithEmailAndPassword(
      String email, String password) async {
    if (_auth == null) throw Exception('Firebase Auth not initialized');
    return await _auth!
        .createUserWithEmailAndPassword(email: email, password: password);
  }

  Future<UserCredential> registerWithEmailAndPassword(
    String email,
    String password,
    String firstName,
    String lastName,
    String role,
  ) async {
    if (_auth == null || _firestore == null) {
      throw Exception('Firebase services not initialized');
    }

    final userCredential = await _auth!.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    await _firestore!
        .collection(AppConstants.usersCollection)
        .doc(userCredential.user!.uid)
        .set({
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'role': role,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return userCredential;
  }

  Future<void> signOut() async {
    if (_auth == null) throw Exception('Firebase Auth not initialized');
    await _auth!.signOut();
  }

  Future<void> resetPassword(String email) async {
    if (_auth == null) throw Exception('Firebase Auth not initialized');
    
    try {
      debugPrint('Attempting to send password reset email to: $email');
      await _auth!.sendPasswordResetEmail(email: email);
      debugPrint('Password reset email sent successfully to: $email');
    } catch (e) {
      debugPrint('Error sending password reset email: $e');
      rethrow;
    }
  }

  Future<void> updatePassword(String newPassword) async {
    if (_auth == null) throw Exception('Firebase Auth not initialized');
    final user = _auth!.currentUser;
    if (user == null) throw Exception('No user logged in');
    await user.updatePassword(newPassword);
  }

  // Firestore Methods
  CollectionReference get collection {
    if (_firestore == null) {
      throw Exception('Firebase Firestore not initialized');
    }
    return _firestore!.collection('events');
  }

  Future<void> addEvent(Map<String, dynamic> eventData) async {
    await collection.add(eventData);
  }

  Future<QuerySnapshot> getEvents() async {
    return await collection.get();
  }

  Stream<QuerySnapshot> streamEvents() {
    return collection.snapshots();
  }

  // Test Firebase Connection
  Future<bool> testConnection() async {
    try {
      // Test Firestore connection
      await _firestore!.collection('test').doc('test').get();

      // Test Realtime Database connection
      await databaseRef.child('test').get();

      // Test Auth connection without signing in
      await _auth!.currentUser?.reload();

      return true;
    } catch (e) {
      debugPrint('Firebase connection error: $e');
      return false;
    }
  }

  // OTP Methods
  Future<void> sendOTP(String phoneNumber) async {
    if (_auth == null) throw Exception('Firebase Auth not initialized');

    try {
      // Ensure phone number starts with +
      if (!phoneNumber.startsWith('+')) {
        phoneNumber = '+$phoneNumber';
      }

      debugPrint('Attempting to send OTP to: $phoneNumber');

      Completer<void> verificationCompleter = Completer<void>();

      await _auth!.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        timeout: const Duration(seconds: 120),
        verificationCompleted: (PhoneAuthCredential credential) async {
          debugPrint('Auto verification completed');
          try {
            await _auth!.signInWithCredential(credential);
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
      debugPrint('Error in sendOTP: $e');
      throw Exception('Failed to send OTP: $e');
    }
  }

  Future<UserCredential> verifyOTP(String phoneNumber, String otp) async {
    if (_auth == null) throw Exception('Firebase Auth not initialized');
    if (_verificationId == null) throw Exception('No verification ID');

    PhoneAuthCredential credential = PhoneAuthProvider.credential(
      verificationId: _verificationId!,
      smsCode: otp,
    );

    return await _auth!.signInWithCredential(credential);
  }

  // Profile Methods
  // Future<UserProfile?> getUserProfile(String userId) async {
  //   if (_firestore == null) {
  //     throw Exception('Firebase Firestore not initialized');
  //   }
  //   final doc = await _firestore!
  //       .collection(AppConstants.usersCollection)
  //       .doc(userId)
  //       .get();
  //   if (doc.exists) {
  //     return UserProfile.fromFirestore(doc);
  //   }
  //   return null;
  // }

  // Future<void> updateUserProfile(UserProfile profile) async {
  //   if (_firestore == null) {
  //     throw Exception('Firebase Firestore not initialized');
  //   }
  //   await _firestore!
  //       .collection(AppConstants.usersCollection)
  //       .doc(profile.id)
  //       .update(profile.toMap());
  // }

  // Event Methods
  Future<void> createEvent(Map<String, dynamic> eventData) async {
    await _firestore!.collection(AppConstants.eventsCollection).add(eventData);
  }

  Stream<QuerySnapshot> getEventsStream() {
    return _firestore!.collection(AppConstants.eventsCollection).snapshots();
  }

  // Chat Methods
  Future<void> createChat(Map<String, dynamic> chatData) async {
    await _firestore!.collection(AppConstants.chatsCollection).add(chatData);
  }

  Stream<QuerySnapshot> getUserChats(String userId) {
    return _firestore!
        .collection(AppConstants.chatsCollection)
        .where('participants', arrayContains: userId)
        .snapshots();
  }

  // Firebase Storage Methods
  FirebaseStorage get storage {
    if (_isInitialized) {
      return FirebaseStorage.instance;
    } else {
      throw Exception('Firebase not initialized');
    }
  }

// Firebase Storage Methods
  Future<String> uploadProfileImage(String userId, File file) async {
    try {
      // Use the file's path if you need it
      final fileRef = storage.ref().child('profiles/$userId/images/${DateTime.now()}.jpg');

      // Upload the file directly (using file instead of filePath as String)
      final uploadTask = fileRef.putFile(file);
      final snapshot = await uploadTask.whenComplete(() => {});
      final downloadUrl = await snapshot.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      throw Exception('Failed to upload profile image: $e');
    }
  }

  Future<String> uploadProfileVideo(String userId, File file) async {
    try {
      // Use the file's path if you need it
      final fileRef = storage.ref().child('profiles/$userId/videos/${DateTime.now()}.mp4');

      // Upload the file directly (using file instead of filePath as String)
      final uploadTask = fileRef.putFile(file);
      final snapshot = await uploadTask.whenComplete(() => {});
      final downloadUrl = await snapshot.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      throw Exception('Failed to upload profile video: $e');
    }
  }

}
