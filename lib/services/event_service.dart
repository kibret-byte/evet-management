import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:final_event/models/event.dart';
import 'package:final_event/constants/app_constants.dart';
import 'package:flutter/foundation.dart';
import '../utils/print_cleanup.dart';

class EventService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection reference
  CollectionReference get _eventsCollection =>
      _firestore.collection(AppConstants.eventsCollection);

  // Create a new event
  Future<String> createEvent({
    required String title,
    required String description,
    required String organizerId,
    required String organizerName,
    required DateTime startDate,
    required DateTime endDate,
    required String location,
    required List<String> skills,
    required String category,
    String? imageUrl,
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
  }) async {
    try {
      final event = Event(
        id: '', // Will be set by Firestore
        title: title,
        description: description,
        organizerId: organizerId,
        organizerName: organizerName,
        startDate: startDate,
        endDate: endDate,
        location: location,
        skills: skills,
        category: category,
        status: EventStatus.upcoming, // Default to published
        imageUrl: imageUrl,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        programs: programs,
        maxAttendees: maxAttendees,
        ticketPrice: ticketPrice,
        contactInfo: contactInfo,
        organizerWebsite: organizerWebsite,
        minAge: minAge,
        maxAge: maxAge,
        registrationDeadline: registrationDeadline,
        isFree: isFree,
        eventType: eventType,
        tags: tags,
      );

      final docRef = await _eventsCollection.add(event.toMap());
      return docRef.id;
    } catch (e) {
      debugPrint('Error creating event: $e');
      rethrow;
    }
  }

  // Get all events
  Stream<List<Event>> getAllEvents() {
    return _eventsCollection
        .orderBy('startDate', descending: false)
        .snapshots()
        .map((snapshot) {
      PrintCleanup.logDatabase('Query', 'events', '${snapshot.docs.length} documents');

      final events = snapshot.docs.map((doc) {
                  PrintCleanup.logDatabase('Processing', 'events', doc.id);
        try {
          final event = Event.fromFirestore(doc);
                      PrintCleanup.logEvent('Parsed', doc.id);
          return event;
        } catch (e) {
                      PrintCleanup.logError('Parsing event from doc ${doc.id}', e);
          return null;
        }
      }).whereType<Event>().toList();

              PrintCleanup.logEvent('Total parsed', null, '${events.length} events');
      return events;
    });
  }



  // Get events by organizer
  Stream<List<Event>> getEventsByOrganizer(String organizerId) {
    return _eventsCollection
        .where('organizerId', isEqualTo: organizerId)
        .orderBy('startDate', descending: false)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) => Event.fromFirestore(doc)).toList();
        });
  }

  // Get events by skill
  Stream<List<Event>> getEventsBySkill(String skill) {
    return _eventsCollection
        .where('skills', arrayContains: skill)
        .where('status', isEqualTo: 'published')
        .orderBy('startDate', descending: false)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) => Event.fromFirestore(doc)).toList();
        });
  }

  // Get events by category
  Stream<List<Event>> getEventsByCategory(String category) {
    return _eventsCollection
        .where('category', isEqualTo: category)
        .where('status', isEqualTo: 'published')
        .orderBy('startDate', descending: false)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) => Event.fromFirestore(doc)).toList();
        });
  }

  // Get events by location (string matching)
  Stream<List<Event>> getEventsByLocation(String locationQuery) {
    return _eventsCollection
        .where('status', isEqualTo: 'published')
        .orderBy('startDate', descending: false)
        .snapshots()
        .map((snapshot) {
          final events = snapshot.docs.map((doc) => Event.fromFirestore(doc)).toList();

          // Filter events by location string (case-insensitive)
          if (locationQuery.isNotEmpty) {
            return events.where((event) =>
              event.location.toLowerCase().contains(locationQuery.toLowerCase())
            ).toList();
          }

          return events;
        });
  }

  // Get a specific event
  Future<Event?> getEvent(String eventId) async {
    try {
      final doc = await _eventsCollection.doc(eventId).get();
      if (!doc.exists) return null;
      return Event.fromFirestore(doc);
    } catch (e) {
      debugPrint('Error getting event: $e');
      rethrow;
    }
  }

  // Update an event
  Future<void> updateEvent(String eventId, Map<String, dynamic> data) async {
    try {
      // Add updatedAt timestamp
      data['updatedAt'] = FieldValue.serverTimestamp();
      await _eventsCollection.doc(eventId).update(data);
    } catch (e) {
      debugPrint('Error updating event: $e');
      rethrow;
    }
  }

  // Delete an event
  Future<void> deleteEvent(String eventId) async {
    try {
      await _eventsCollection.doc(eventId).delete();
    } catch (e) {
      debugPrint('Error deleting event: $e');
      rethrow;
    }
  }

  // Get user's recommended events based on skills
  Stream<List<Event>> getRecommendedEvents(List<String> userSkills) {
    const String tag = "[EventService]";

    if (userSkills.isEmpty) {
      PrintCleanup.logWarning('User skills are empty. Returning all events.');
      return getAllEvents();
    }

    PrintCleanup.log('Fetching recommended events for user skills: $userSkills');

    return _eventsCollection
        .where('skills', arrayContainsAny: userSkills)

        .orderBy('startDate', descending: false)
        .snapshots()
        .map((snapshot) {
              PrintCleanup.logDatabase('Query', 'events', '${snapshot.docs.length} documents');

      final events = snapshot.docs.map((doc) {
        final event = Event.fromFirestore(doc);
                  PrintCleanup.logEvent('Loaded', null, event.title);
        return event;
      }).toList();

      // Sort events by relevance (number of matching skills)
      events.sort((a, b) {
        final aMatches = a.skills.where((skill) => userSkills.contains(skill)).length;
        final bMatches = b.skills.where((skill) => userSkills.contains(skill)).length;
        PrintCleanup.log('Comparing "${a.title}" ($aMatches matches) with "${b.title}" ($bMatches matches)');
        return bMatches.compareTo(aMatches); // Descending order
      });

              PrintCleanup.logEvent('Sorted by skill relevance', null, '${events.length} events');
      return events;
    });
  }

  // Get events with pagination for large lists
  Stream<List<Event>> getEventsWithPagination(int offset, int pageSize) {
    debugPrint('🔄 [EventService] Loading events with pagination: offset=$offset, pageSize=$pageSize');
    
    return _eventsCollection
        .orderBy('startDate', descending: false)
        .limit(pageSize)
        .startAfter([offset]) // Start after the offset
        .snapshots()
        .map((snapshot) {
      PrintCleanup.logDatabase('Pagination Query', 'events', '${snapshot.docs.length} documents (offset: $offset)');

      final events = snapshot.docs.map((doc) {
        PrintCleanup.logDatabase('Processing', 'events', doc.id);
        try {
          final event = Event.fromFirestore(doc);
          PrintCleanup.logEvent('Parsed', doc.id);
          return event;
        } catch (e) {
          PrintCleanup.logError('Parsing event from doc ${doc.id}', e);
          return null;
        }
      }).whereType<Event>().toList();

      PrintCleanup.logEvent('Total parsed (pagination)', null, '${events.length} events');
      return events;
    });
  }

  // Alternative pagination method using cursor-based approach
  Stream<List<Event>> getEventsWithCursorPagination({
    required int pageSize,
    DocumentSnapshot? lastDocument,
  }) {
    debugPrint('🔄 [EventService] Loading events with cursor pagination: pageSize=$pageSize');
    
    Query query = _eventsCollection
        .orderBy('startDate', descending: false)
        .limit(pageSize);
    
    if (lastDocument != null) {
      query = query.startAfterDocument(lastDocument);
    }
    
    return query.snapshots().map((snapshot) {
      PrintCleanup.logDatabase('Cursor Pagination Query', 'events', '${snapshot.docs.length} documents');

      final events = snapshot.docs.map((doc) {
        PrintCleanup.logDatabase('Processing', 'events', doc.id);
        try {
          final event = Event.fromFirestore(doc);
          PrintCleanup.logEvent('Parsed', doc.id);
          return event;
        } catch (e) {
          PrintCleanup.logError('Parsing event from doc ${doc.id}', e);
          return null;
        }
      }).whereType<Event>().toList();

      PrintCleanup.logEvent('Total parsed (cursor pagination)', null, '${events.length} events');
      return events;
    });
  }

  /// Dispose of service resources
  void dispose() {
    debugPrint('🔄 Disposing EventService resources');
    
    // Clear any cached data or resources
    // Note: This service doesn't maintain persistent state that needs disposal
    // but we include this for consistency and future extensibility
    
    debugPrint('✅ EventService resources disposed successfully');
  }
}
