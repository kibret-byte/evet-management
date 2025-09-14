import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import '../../firebase_options.dart';

/// A singleton service that provides access to Firebase services.
/// This class initializes Firebase and provides access to Auth, Firestore,
/// Realtime Database, and Storage.
class FirebaseCoreService {
  // Singleton pattern implementation
  static final FirebaseCoreService _instance = FirebaseCoreService._internal();
  factory FirebaseCoreService() => _instance;
  FirebaseCoreService._internal();

  // Firebase service instances
  FirebaseDatabase? _database;
  FirebaseAuth? _auth;
  FirebaseFirestore? _firestore;
  FirebaseStorage? _storage;

  // Initialization status
  bool _isInitialized = false;

  /// Returns true if Firebase has been initialized
  bool get isInitialized => _isInitialized;

  /// Returns the FirebaseAuth instance
  FirebaseAuth get auth {
    _checkInitialization();
    return _auth!;
  }

  /// Returns the FirebaseFirestore instance
  FirebaseFirestore get firestore {
    _checkInitialization();
    return _firestore!;
  }

  /// Returns the FirebaseDatabase instance
  FirebaseDatabase get database {
    _checkInitialization();
    return _database!;
  }

  /// Returns the FirebaseStorage instance
  FirebaseStorage get storage {
    _checkInitialization();
    return _storage!;
  }

  /// Initializes Firebase with the default options
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _database = FirebaseDatabase.instance;
      _auth = FirebaseAuth.instance;
      _firestore = FirebaseFirestore.instance;
      _storage = FirebaseStorage.instance;
      _isInitialized = true;
      debugPrint('Firebase initialized successfully');
    } catch (e, stackTrace) {
      debugPrint('Error initializing Firebase: $e');
      debugPrint('Stack trace: $stackTrace');
      throw FirebaseException(
        plugin: 'firebase_core',
        message: 'Failed to initialize Firebase: $e',
      );
    }
  }

  /// Checks if Firebase has been initialized and throws an exception if not
  void _checkInitialization() {
    if (!_isInitialized) {
      throw FirebaseException(
        plugin: 'firebase_core',
        message: 'Firebase not initialized. Call initialize() first.',
      );
    }
  }

  /// Tests the connection to Firebase services
  Future<bool> testConnection() async {
    _checkInitialization();

    try {
      // Test Firestore connection
      await _firestore!.collection('test').doc('test').get();

      // Test Realtime Database connection
      await _database!.ref().child('test').get();

      // Test Auth connection without signing in
      await _auth!.currentUser?.reload();

      return true;
    } catch (e) {
      debugPrint('Firebase connection error: $e');
      return false;
    }
  }
}
