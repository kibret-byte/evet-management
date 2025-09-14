import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:final_event/models/experience.dart';
import 'package:final_event/models/gallary.dart';

class ProfileSummary {
  final String? title;
  final String? description;
  final String? pictureUrl;
  final String? videoUrl;

  ProfileSummary({
    this.title,
    this.description,
    this.pictureUrl,
    this.videoUrl,
  });

  factory ProfileSummary.fromMap(Map<String, dynamic>? data) {
    if (data == null) return ProfileSummary();
    
    return ProfileSummary(
      title: data['title'],
      description: data['description'],
      pictureUrl: data['pictureUrl'],
      videoUrl: data['videoUrl'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'pictureUrl': pictureUrl,
      'videoUrl': videoUrl,
    };
  }
}

class ArtistProfile {
  final String userId;
  final String firstName;
  final String lastName;
  final String email;
  final String? phoneNumber;
  final DateTime? birthDate;
  final String? address1;
  final String? address2;
  final String? cityName;
  final String? region;
  final String? state;
  final String? zipCode;
  final ProfileSummary? summary;
  final List<String> skills;
  final List<Experience> experiences;
  final Gallary gallary;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  ArtistProfile({
    required this.userId,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.phoneNumber,
    this.birthDate,
    this.address1,
    this.address2,
    this.cityName,
    this.region,
    this.state,
    this.zipCode,
    this.summary,
    required this.skills,
    required this.experiences,
    required this.gallary,
    this.createdAt,
    this.updatedAt,
  });

  factory ArtistProfile.fromMap(Map<String, dynamic> data) {
    return ArtistProfile(
      userId: data['userId'] ?? '',
      firstName: data['firstName'] ?? '',
      lastName: data['lastName'] ?? '',
      email: data['email'] ?? '',
      phoneNumber: data['phoneNumber'],
      birthDate: (data['birthDate'] as Timestamp?)?.toDate(),
      address1: data['address1'],
      address2: data['address2'],
      cityName: data['cityName'],
      region: data['region'],
      state: data['state'],
      zipCode: data['zipCode'],
      summary: data['summary'] != null
          ? ProfileSummary.fromMap(data['summary'])
          : null,
      skills: List<String>.from(data['skills'] ?? []),
      experiences: (data['experiences'] as List<dynamic>?)
          ?.map((e) => Experience.fromMap(e))
          .toList() ??
          [],
      gallary: data['gallary'] != null
          ? Gallary.fromMap(data['gallary'])
          : Gallary.empty(), // You’ll define an `empty()` constructor
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'phoneNumber': phoneNumber,
      'birthDate': birthDate != null ? Timestamp.fromDate(birthDate!) : null,
      'address1': address1,
      'address2': address2,
      'cityName': cityName,
      'region': region,
      'state': state,
      'zipCode': zipCode,
      'summary': summary?.toMap(),
      'skills': skills,
      'experiences': experiences.map((e) => e.toMap()).toList(),
      'gallary': gallary.toMap(),
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : null,
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }
}
