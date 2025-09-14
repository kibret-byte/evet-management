import 'package:cloud_firestore/cloud_firestore.dart';

class UserDetails {
  final String id;
  final String firstName;
  final String lastName;
  final String? displayName;
  final String email;
  final String? photoURL;
  final String? bio;
  final String? phone;
  final String? website;
  final String? location;
  final List<String> skills;
  final List<String> interests;
  final DateTime createdAt;
  final DateTime? updatedAt;

  UserDetails({
    required this.id,
    required this.firstName,
    required this.lastName,
    this.displayName,
    required this.email,
    this.photoURL,
    this.bio,
    this.phone,
    this.website,
    this.location,
    this.skills = const [],
    this.interests = const [],
    required this.createdAt,
    this.updatedAt,
  });

  // Factory method to create a UserDetails from a Firestore document
  factory UserDetails.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    return UserDetails(
      id: doc.id,
      firstName: data['firstName'] as String? ?? '',
      lastName: data['lastName'] as String? ?? '',
      displayName: data['displayName'] as String?,
      email: data['email'] as String? ?? '',
      photoURL: data['photoURL'] as String?,
      bio: data['bio'] as String?,
      phone: data['phone'] as String?,
      website: data['website'] as String?,
      location: data['location'] as String?,
      skills: List<String>.from(data['skills'] ?? []),
      interests: List<String>.from(data['interests'] ?? []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  // Safe factory method with better error handling
  factory UserDetails.fromDynamic(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    List<String> parseStringList(dynamic value) {
      if (value == null) return [];
      if (value is List) {
        return value.map((item) => item.toString()).toList();
      }
      return [];
    }

    return UserDetails(
      id: doc.id,
      firstName: data['firstName']?.toString() ?? '',
      lastName: data['lastName']?.toString() ?? '',
      displayName: data['displayName']?.toString(),
      email: data['email']?.toString() ?? '',
      photoURL: data['photoURL']?.toString(),
      bio: data['bio']?.toString(),
      phone: data['phone']?.toString(),
      website: data['website']?.toString(),
      location: data['location']?.toString(),
      skills: parseStringList(data['skills']),
      interests: parseStringList(data['interests']),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  @override
  String toString() {
    return '''
UserDetails:
  ID: $id
  First Name: $firstName
  Last Name: $lastName
  Display Name: ${displayName ?? "N/A"}
  Email: $email
  Photo URL: ${photoURL ?? "N/A"}
  Bio: ${bio ?? "N/A"}
  Phone: ${phone ?? "N/A"}
  Website: ${website ?? "N/A"}
  Location: ${location ?? "N/A"}
  Skills: ${skills.isEmpty ? "None" : skills.join(", ")}
  Interests: ${interests.isEmpty ? "None" : interests.join(", ")}
  Created At: ${createdAt.toIso8601String()}
  Updated At: ${updatedAt?.toIso8601String() ?? "N/A"}
''';
  }

  // Convert to a Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'displayName': displayName,
      'email': email,
      'photoURL': photoURL,
      'bio': bio,
      'phone': phone,
      'website': website,
      'location': location,
      'skills': skills,
      'interests': interests,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }
}
