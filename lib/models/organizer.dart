import 'package:cloud_firestore/cloud_firestore.dart';

class Organizer {
  final String id;
  final String email;
  final String firstName;
  final String lastName;
  final String? phoneNumber;
  final String? bio;
  final String? website;
  final String? company;
  final String? displayName;
  final String role;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int totalEvents;
  final int activeEvents;

  Organizer({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    this.phoneNumber,
    this.bio,
    this.website,
    this.company,
    this.displayName,
    required this.role,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.totalEvents = 0,
    this.activeEvents = 0,
  });

  String get fullName => '$firstName $lastName'.trim();
  String get initials => '${firstName.isNotEmpty ? firstName[0] : ''}${lastName.isNotEmpty ? lastName[0] : ''}'.toUpperCase();

  factory Organizer.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Organizer(
      id: doc.id,
      email: data['email'] ?? '',
      firstName: data['firstName'] ?? '',
      lastName: data['lastName'] ?? '',
      phoneNumber: data['phoneNumber'],
      bio: data['bio'],
      website: data['website'],
      company: data['company'],
      displayName: data['displayName'],
      role: data['role'] ?? 'organizer',
      isActive: data['isActive'] ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      totalEvents: data['totalEvents'] ?? 0,
      activeEvents: data['activeEvents'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'firstName': firstName,
      'lastName': lastName,
      'phoneNumber': phoneNumber,
      'bio': bio,
      'website': website,
      'company': company,
      'displayName': '$firstName $lastName'.trim(),
      'role': role,
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
      'totalEvents': totalEvents,
      'activeEvents': activeEvents,
    };
  }

  Organizer copyWith({
    String? firstName,
    String? lastName,
    String? phoneNumber,
    String? bio,
    String? website,
    String? company,
    int? totalEvents,
    int? activeEvents,
  }) {
    return Organizer(
      id: id,
      email: email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      bio: bio ?? this.bio,
      website: website ?? this.website,
      company: company ?? this.company,
      displayName: '${firstName ?? this.firstName} ${lastName ?? this.lastName}'.trim(),
      role: role,
      isActive: isActive,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      totalEvents: totalEvents ?? this.totalEvents,
      activeEvents: activeEvents ?? this.activeEvents,
    );
  }
}
