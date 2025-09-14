import 'package:cloud_firestore/cloud_firestore.dart';

class Artist {
  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final String? phoneNumber;
  final String? bio;
  final List<String> skills;
  final String? profileImageUrl;
  final DateTime createdAt;
  final bool isAvailable;
  final double? rating;
  final int totalProjects;

  Artist({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.phoneNumber,
    this.bio,
    this.skills = const [],
    this.profileImageUrl,
    required this.createdAt,
    this.isAvailable = true,
    this.rating,
    this.totalProjects = 0,
  });

  String get fullName => '$firstName $lastName';
  String get initials => '${firstName.isNotEmpty ? firstName[0] : ''}${lastName.isNotEmpty ? lastName[0] : ''}'.toUpperCase();

  factory Artist.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return Artist(
      id: doc.id,
      firstName: data['firstName'] ?? '',
      lastName: data['lastName'] ?? '',
      email: data['email'] ?? '',
      phoneNumber: data['phoneNumber'],
      bio: data['bio'],
      skills: List<String>.from(data['skills'] ?? []),
      profileImageUrl: data['profileImageUrl'],
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      isAvailable: data['isAvailable'] ?? true,
      rating: data['rating']?.toDouble(),
      totalProjects: data['totalProjects'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'phoneNumber': phoneNumber,
      'bio': bio,
      'skills': skills,
      'profileImageUrl': profileImageUrl,
      'createdAt': Timestamp.fromDate(createdAt),
      'isAvailable': isAvailable,
      'rating': rating,
      'totalProjects': totalProjects,
      'role': 'artist',
    };
  }
}
// TODO Implement this library.
