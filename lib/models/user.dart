import 'package:cloud_firestore/cloud_firestore.dart';
import 'user_role.dart';

class User {
  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final String? phoneNumber;
  final UserRole role;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? profilePictureUrl;
  final Map<String, dynamic>? metadata;
  final List<String> skills;

  User({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.phoneNumber,
    required this.role,
    required this.createdAt,
    required this.updatedAt,
    this.profilePictureUrl,
    this.metadata,
    this.skills = const [], // ✅ default empty list if not provided
  });

  factory User.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return User(
      id: doc.id,
      firstName: data['firstName'] ?? '',
      lastName: data['lastName'] ?? '',
      email: data['email'] ?? '',
      phoneNumber: data['phoneNumber'],
      role: _userRoleFromString(data['role']),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      profilePictureUrl: data['profilePictureUrl'],
      metadata: data['metadata'],
      skills: List<String>.from(data['skills'] ?? []), // ✅ parse skills
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'phoneNumber': phoneNumber,
      'role': role.toString().split('.').last,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'profilePictureUrl': profilePictureUrl,
      'metadata': metadata,
      'skills': skills, // ✅ include skills when saving
    };
  }

  String get fullName => '$firstName $lastName';

  static UserRole _userRoleFromString(String? roleStr) {
    if (roleStr == null) return UserRole.client;

    switch (roleStr.toLowerCase()) {
      case 'admin':
        return UserRole.admin;
      case 'artist':
        return UserRole.serviceProvider;
      case 'user':
      case 'normal':
        return UserRole.client;
      default:
        return UserRole.client;
    }
  }
}
