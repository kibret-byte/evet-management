import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

enum EventStatus {
  upcoming,
  cancelled,
  completed,
  deactivated;
}

class Event {
  final String id;
  final String title;
  final String description;
  final String organizerId;
  final String organizerName;
  final DateTime startDate;
  final DateTime endDate;
  final String location;
  final List<String> skills;
  final String category;
  final EventStatus status;
  final String? imageUrl;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool? isFeatured;
  final List<Map<String, dynamic>>? programs;
  final int? maxAttendees;
  final double? ticketPrice;
  final String? contactInfo;
  final String? organizerWebsite;
  final int? minAge;
  final int? maxAge;
  final DateTime? registrationDeadline;
  final bool? isFree;
  final String? eventType;
  final List<String>? tags;
  final int? likeCount;
  final int? commentCount;

  Event({
    required this.id,
    required this.title,
    required this.description,
    required this.organizerId,
    required this.organizerName,
    required this.startDate,
    required this.endDate,
    required this.location,
    required this.skills,
    required this.category,
    required this.status,
    this.imageUrl,
    required this.createdAt,
    required this.updatedAt,
    this.isFeatured,
    this.programs,
    this.maxAttendees,
    this.ticketPrice,
    this.contactInfo,
    this.organizerWebsite,
    this.minAge,
    this.maxAge,
    this.registrationDeadline,
    this.isFree,
    this.eventType,
    this.tags,
    this.likeCount,
    this.commentCount,
  });

  factory Event.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return Event(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      organizerId: data['organizerId'] ?? '',
      organizerName: data['organizerName'] ?? '',
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate: (data['endDate'] as Timestamp).toDate(),
      location: data['location'] ?? '',
      skills: List<String>.from(data['skills'] ?? []),
      category: data['category'] ?? '',
      status: _parseEventStatus(data['status']),
      imageUrl: data['imageUrl'],
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
      isFeatured: data['isFeatured'],
      programs: data['programs'] != null
          ? List<Map<String, dynamic>>.from(data['programs'])
          : null,
      maxAttendees: data['maxAttendees'],
      ticketPrice: data['ticketPrice']?.toDouble(),
      contactInfo: data['contactInfo'],
      organizerWebsite: data['organizerWebsite'],
      minAge: data['minAge'],
      maxAge: data['maxAge'],
      registrationDeadline: data['registrationDeadline'] != null
          ? (data['registrationDeadline'] as Timestamp).toDate()
          : null,
      isFree: data['isFree'],
      eventType: data['eventType'],
      tags: data['tags'] != null ? List<String>.from(data['tags']) : null,
      likeCount: data['likeCount'] ?? 0,
      commentCount: data['commentCount'] ?? 0,
    );
  }

  static EventStatus _parseEventStatus(String? status) {
    debugPrint('Parsing event status: "$status"');
    switch (status?.toLowerCase()) { // Add toLowerCase() for case-insensitive comparison
      case 'upcoming':
        return EventStatus.upcoming;
      case 'cancelled':
      case 'canceled': // Handle both spellings
        return EventStatus.cancelled;
      case 'completed':
        return EventStatus.completed;
      case 'deactivated':
        return EventStatus.deactivated;
      default:
        debugPrint('Unknown status "$status", defaulting to upcoming');
        return EventStatus.upcoming;
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'organizerId': organizerId,
      'organizerName': organizerName,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'location': location,
      'skills': skills,
      'category': category,
      'status': status.toString().split('.').last,
      'imageUrl': imageUrl,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'isFeatured': isFeatured,
      'programs': programs,
      'maxAttendees': maxAttendees,
      'ticketPrice': ticketPrice,
      'contactInfo': contactInfo,
      'organizerWebsite': organizerWebsite,
      'minAge': minAge,
      'maxAge': maxAge,
      'registrationDeadline': registrationDeadline != null
          ? Timestamp.fromDate(registrationDeadline!)
          : null,
      'isFree': isFree,
      'eventType': eventType,
      'tags': tags,
      'likeCount': likeCount ?? 0,
      'commentCount': commentCount ?? 0,
    };
  }

  Event copyWith({
    String? id,
    String? title,
    String? description,
    String? organizerId,
    String? organizerName,
    DateTime? startDate,
    DateTime? endDate,
    String? location,
    List<String>? skills,
    String? category,
    EventStatus? status,
    String? imageUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isFeatured,
    List<Map<String, dynamic>>? programs,
    int? maxAttendees,
    double? ticketPrice,
    String? contactInfo,
    String? organizerWebsite,
    int? minAge,
    int? maxAge,
    DateTime? registrationDeadline,
    bool? isFree,
    String? eventType,
    List<String>? tags,
    int? likeCount,
    int? commentCount,
  }) {
    return Event(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      organizerId: organizerId ?? this.organizerId,
      organizerName: organizerName ?? this.organizerName,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      location: location ?? this.location,
      skills: skills ?? this.skills,
      category: category ?? this.category,
      status: status ?? this.status,
      imageUrl: imageUrl ?? this.imageUrl,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isFeatured: isFeatured ?? this.isFeatured,
      programs: programs ?? this.programs,
      maxAttendees: maxAttendees ?? this.maxAttendees,
      ticketPrice: ticketPrice ?? this.ticketPrice,
      contactInfo: contactInfo ?? this.contactInfo,
      organizerWebsite: organizerWebsite ?? this.organizerWebsite,
      minAge: minAge ?? this.minAge,
      maxAge: maxAge ?? this.maxAge,
      registrationDeadline: registrationDeadline ?? this.registrationDeadline,
      isFree: isFree ?? this.isFree,
      eventType: eventType ?? this.eventType,
      tags: tags ?? this.tags,
      likeCount: likeCount ?? this.likeCount,
      commentCount: commentCount ?? this.commentCount,
    );
  }

  // Helper methods
  bool get isUpcoming => startDate.isAfter(DateTime.now()) || 
                        (startDate.isBefore(DateTime.now()) && endDate.isAfter(DateTime.now()));
  bool get isActive => status == EventStatus.upcoming && isUpcoming;
  bool get isPast => endDate.isBefore(DateTime.now());

  String get statusDisplayName {
    switch (status) {


      case EventStatus.upcoming:
        return 'upcoming';
      case EventStatus.cancelled:
        return 'Cancelled';
      case EventStatus.completed:
        return 'Completed';
      case EventStatus.deactivated:
        return 'Deactivated';
    }
  }

  String get priceDisplay {
    if (isFree == true) return 'Free';
    if (ticketPrice != null && ticketPrice! > 0) {
      return '€${ticketPrice!.toStringAsFixed(2)}';
    }
    return 'Price Not defined';
  }
}
