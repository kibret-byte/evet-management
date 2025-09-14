import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';
import 'package:path/path.dart' as path;

class FirebaseService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Upload profile image to Firebase Storage
  Future<String> uploadProfileImage(String userId, File imageFile) async {
    // Create a unique filename using UUID
    final fileExtension = path.extension(imageFile.path);
    final fileName = '${const Uuid().v4()}$fileExtension';

    // Reference to the file location in Firebase Storage
    final storageRef = _storage.ref().child('profile_images/$userId/$fileName');

    // Upload the file
    final uploadTask = storageRef.putFile(imageFile);
    final snapshot = await uploadTask.whenComplete(() => null);

    // Get the download URL
    final downloadUrl = await snapshot.ref.getDownloadURL();

    return downloadUrl;
  }

  // Upload video file to Firebase Storage
  Future<String> uploadVideoFile(String userId, File videoFile) async {
    // Create a unique filename using UUID
    final fileExtension = path.extension(videoFile.path);
    final fileName = '${const Uuid().v4()}$fileExtension';

    // Reference to the file location in Firebase Storage
    final storageRef = _storage.ref().child('profile_videos/$userId/$fileName');

    // Upload the file
    final uploadTask = storageRef.putFile(videoFile);
    final snapshot = await uploadTask.whenComplete(() => null);

    // Get the download URL
    final downloadUrl = await snapshot.ref.getDownloadURL();

    return downloadUrl;
  }

  // Upload event image to Firebase Storage
  Future<String> uploadEventImage(String eventId, File imageFile) async {
    // Create a unique filename using UUID
    final fileExtension = path.extension(imageFile.path);
    final fileName = '${const Uuid().v4()}$fileExtension';

    // Reference to the file location in Firebase Storage
    final storageRef = _storage.ref().child('event_images/$eventId/$fileName');

    // Upload the file
    final uploadTask = storageRef.putFile(imageFile);
    final snapshot = await uploadTask.whenComplete(() => null);

    // Get the download URL
    final downloadUrl = await snapshot.ref.getDownloadURL();

    return downloadUrl;
  }

  // Get user data from Firestore
  Future<Map<String, dynamic>?> getUserData(String userId) async {
    try {
      final docSnapshot = await _firestore.collection('users').doc(userId).get();
      return docSnapshot.data();
    } catch (e) {
      print('Error getting user data: $e');
      return null;
    }
  }

  // Update user data in Firestore
  Future<void> updateUserData(String userId, Map<String, dynamic> data) async {
    try {
      await _firestore.collection('users').doc(userId).update(data);
    } catch (e) {
      print('Error updating user data: $e');
      rethrow;
    }
  }

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Check if user is logged in
  bool get isUserLoggedIn => _auth.currentUser != null;

  // Sign out
  Future<void> signOut() async {
    await _auth.signOut();
  }
}
