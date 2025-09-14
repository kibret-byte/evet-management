import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:final_event/models/event.dart';
import 'package:final_event/constants/app_constants.dart';
import 'package:flutter/foundation.dart';
import 'package:final_event/utils/performance_monitor.dart';
import 'package:final_event/utils/memory_optimizer.dart';

class EnhancedEventService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final MemoryOptimizer _memoryOptimizer = MemoryOptimizer();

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
    PerformanceMonitor().startOperation('create_event');
    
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
      
      // Clear cache after creating new event
      _memoryOptimizer.clearCacheByPattern('events_');
      
      PerformanceMonitor().endOperation('create_event');
      return docRef.id;
    } catch (e) {
      debugPrint('Error creating event: $e');
      PerformanceMonitor().endOperation('create_event');
      rethrow;
    }
  }

  // Get all events (including deactivated for admin view)
  Stream<List<Event>> getAllEvents({bool includeDeactivated = false}) {
    PerformanceMonitor().startOperation('get_all_events');
    
    // Check cache first
    final cacheKey = 'all_events_${includeDeactivated}';
    final cachedEvents = _memoryOptimizer.getCachedObject(cacheKey) as List<Event>?;
    
    if (cachedEvents != null) {
      debugPrint('Using cached events: ${cachedEvents.length}');
      PerformanceMonitor().endOperation('get_all_events');
      return Stream.value(cachedEvents);
    }

    Query query = _eventsCollection.orderBy('startDate', descending: false);

    if (!includeDeactivated) {
      query = query.where('status', whereNotIn: ['deactivated']);
    }

    return query.snapshots().map((snapshot) {
      final events = snapshot.docs.map((doc) => Event.fromFirestore(doc)).toList();
      
      // Cache the events
      _memoryOptimizer.cacheObject(cacheKey, events, timeout: const Duration(minutes: 5));
      
      PerformanceMonitor().endOperation('get_all_events');
      return events;
    });
  }

  // Get upcoming events only
  Stream<List<Event>> getUpcomingEvents() {
    PerformanceMonitor().startOperation('get_upcoming_events');
    
    // Check cache first
    final cachedEvents = _memoryOptimizer.getCachedObject('upcoming_events') as List<Event>?;
    
    if (cachedEvents != null) {
      debugPrint('Using cached upcoming events: ${cachedEvents.length}');
      PerformanceMonitor().endOperation('get_upcoming_events');
      return Stream.value(cachedEvents);
    }

    return _eventsCollection
        .where('status', isEqualTo: 'published')
        .where('startDate', isGreaterThan: Timestamp.now())
        .orderBy('startDate', descending: false)
        .snapshots()
        .map((snapshot) {
      final events = snapshot.docs.map((doc) => Event.fromFirestore(doc)).toList();
      
      // Cache the events
      _memoryOptimizer.cacheObject('upcoming_events', events, timeout: const Duration(minutes: 3));
      
      PerformanceMonitor().endOperation('get_upcoming_events');
      return events;
    });
  }

  // Get deactivated events (admin only)
  Stream<List<Event>> getDeactivatedEvents() {
    PerformanceMonitor().startOperation('get_deactivated_events');
    
    return _eventsCollection
        .where('status', isEqualTo: 'deactivated')
        .orderBy('startDate', descending: false)
        .snapshots()
        .map((snapshot) {
      final events = snapshot.docs.map((doc) => Event.fromFirestore(doc)).toList();
      PerformanceMonitor().endOperation('get_deactivated_events');
      return events;
    });
  }

  // Get events by organizer
  Stream<List<Event>> getEventsByOrganizer(String organizerId) {
    PerformanceMonitor().startOperation('get_events_by_organizer');
    
    // Check cache first
    final cacheKey = 'events_organizer_$organizerId';
    final cachedEvents = _memoryOptimizer.getCachedObject(cacheKey) as List<Event>?;
    
    if (cachedEvents != null) {
      debugPrint('Using cached organizer events: ${cachedEvents.length}');
      PerformanceMonitor().endOperation('get_events_by_organizer');
      return Stream.value(cachedEvents);
    }

    return _eventsCollection
        .where('organizerId', isEqualTo: organizerId)
        .orderBy('startDate', descending: false)
        .snapshots()
        .map((snapshot) {
      final events = snapshot.docs.map((doc) => Event.fromFirestore(doc)).toList();
      
      // Cache the events
      _memoryOptimizer.cacheObject(cacheKey, events, timeout: const Duration(minutes: 5));
      
      PerformanceMonitor().endOperation('get_events_by_organizer');
      return events;
    });
  }

  // Get events by skill
  Stream<List<Event>> getEventsBySkill(String skill) {
    PerformanceMonitor().startOperation('get_events_by_skill');
    
    // Check cache first
    final cacheKey = 'events_skill_$skill';
    final cachedEvents = _memoryOptimizer.getCachedObject(cacheKey) as List<Event>?;
    
    if (cachedEvents != null) {
      debugPrint('Using cached skill events: ${cachedEvents.length}');
      PerformanceMonitor().endOperation('get_events_by_skill');
      return Stream.value(cachedEvents);
    }

    return _eventsCollection
        .where('skills', arrayContains: skill)
        .where('status', whereIn: ['published', 'draft'])
        .orderBy('startDate', descending: false)
        .snapshots()
        .map((snapshot) {
      final events = snapshot.docs.map((doc) => Event.fromFirestore(doc)).toList();
      
      // Cache the events
      _memoryOptimizer.cacheObject(cacheKey, events, timeout: const Duration(minutes: 5));
      
      PerformanceMonitor().endOperation('get_events_by_skill');
      return events;
    });
  }

  // Get events by category
  Stream<List<Event>> getEventsByCategory(String category) {
    PerformanceMonitor().startOperation('get_events_by_category');
    
    // Check cache first
    final cacheKey = 'events_category_$category';
    final cachedEvents = _memoryOptimizer.getCachedObject(cacheKey) as List<Event>?;
    
    if (cachedEvents != null) {
      debugPrint('Using cached category events: ${cachedEvents.length}');
      PerformanceMonitor().endOperation('get_events_by_category');
      return Stream.value(cachedEvents);
    }

    return _eventsCollection
        .where('category', isEqualTo: category)
        .where('status', whereIn: ['published', 'draft'])
        .orderBy('startDate', descending: false)
        .snapshots()
        .map((snapshot) {
      final events = snapshot.docs.map((doc) => Event.fromFirestore(doc)).toList();
      
      // Cache the events
      _memoryOptimizer.cacheObject(cacheKey, events, timeout: const Duration(minutes: 5));
      
      PerformanceMonitor().endOperation('get_events_by_category');
      return events;
    });
  }

  // Get events by location (string matching)
  Stream<List<Event>> getEventsByLocation(String locationQuery) {
    PerformanceMonitor().startOperation('get_events_by_location');
    
    // Check cache first
    final cacheKey = 'events_location_$locationQuery';
    final cachedEvents = _memoryOptimizer.getCachedObject(cacheKey) as List<Event>?;
    
    if (cachedEvents != null) {
      debugPrint('Using cached location events: ${cachedEvents.length}');
      PerformanceMonitor().endOperation('get_events_by_location');
      return Stream.value(cachedEvents);
    }

    return _eventsCollection
        .where('status', whereIn: ['published', 'draft'])
        .orderBy('startDate', descending: false)
        .snapshots()
        .map((snapshot) {
      final events = snapshot.docs.map((doc) => Event.fromFirestore(doc)).toList();

      // Filter events by location string (case-insensitive)
      List<Event> filteredEvents;
      if (locationQuery.isNotEmpty) {
        filteredEvents = events.where((event) =>
            event.location.toLowerCase().contains(locationQuery.toLowerCase())
        ).toList();
      } else {
        filteredEvents = events;
      }
      
      // Cache the events
      _memoryOptimizer.cacheObject(cacheKey, filteredEvents, timeout: const Duration(minutes: 5));
      
      PerformanceMonitor().endOperation('get_events_by_location');
      return filteredEvents;
    });
  }

  // Get a specific event
  Future<Event?> getEvent(String eventId) async {
    PerformanceMonitor().startOperation('get_event');
    
    try {
      // Check cache first
      final cacheKey = 'event_$eventId';
      final cachedEvent = _memoryOptimizer.getCachedObject(cacheKey) as Event?;
      
      if (cachedEvent != null) {
        debugPrint('Using cached event: ${cachedEvent.title}');
        PerformanceMonitor().endOperation('get_event');
        return cachedEvent;
      }

      final doc = await _eventsCollection.doc(eventId).get();
      if (!doc.exists) {
        PerformanceMonitor().endOperation('get_event');
        return null;
      }
      
      final event = Event.fromFirestore(doc);
      
      // Cache the event
      _memoryOptimizer.cacheObject(cacheKey, event, timeout: const Duration(minutes: 10));
      
      PerformanceMonitor().endOperation('get_event');
      return event;
    } catch (e) {
      debugPrint('Error getting event: $e');
      PerformanceMonitor().endOperation('get_event');
      rethrow;
    }
  }

  // Update an event
  Future<void> updateEvent(String eventId, Map<String, dynamic> data) async {
    PerformanceMonitor().startOperation('update_event');
    
    try {
      // Add updatedAt timestamp
      data['updatedAt'] = FieldValue.serverTimestamp();
      await _eventsCollection.doc(eventId).update(data);
      
      // Clear cache after updating event
      _memoryOptimizer.clearCacheByPattern('event_$eventId');
      _memoryOptimizer.clearCacheByPattern('events_');
      
      PerformanceMonitor().endOperation('update_event');
    } catch (e) {
      debugPrint('Error updating event: $e');
      PerformanceMonitor().endOperation('update_event');
      rethrow;
    }
  }

  // Delete an event
  Future<void> deleteEvent(String eventId) async {
    PerformanceMonitor().startOperation('delete_event');
    
    try {
      await _eventsCollection.doc(eventId).delete();
      
      // Clear cache after deleting event
      _memoryOptimizer.clearCacheByPattern('event_$eventId');
      _memoryOptimizer.clearCacheByPattern('events_');
      
      PerformanceMonitor().endOperation('delete_event');
    } catch (e) {
      debugPrint('Error deleting event: $e');
      PerformanceMonitor().endOperation('delete_event');
      rethrow;
    }
  }

  // Deactivate an event (admin action)
  Future<void> deactivateEvent(String eventId) async {
    try {
      await updateEvent(eventId, {
        'status': 'deactivated',
        'deactivatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error deactivating event: $e');
      rethrow;
    }
  }

  // Reactivate an event (admin action)
  Future<void> reactivateEvent(String eventId) async {
    try {
      await updateEvent(eventId, {
        'status': 'published',
        'reactivatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error reactivating event: $e');
      rethrow;
    }
  }

  // Get user's recommended events based on skills
  Stream<List<Event>> getRecommendedEvents(List<String> userSkills) {
    const String tag = "[EnhancedEventService]";

    if (userSkills.isEmpty) {
      print('$tag User skills are empty. Returning published events.');
      return _eventsCollection
          .where('status', isEqualTo: 'published')
          .orderBy('startDate', descending: false)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs.map((doc) => Event.fromFirestore(doc)).toList();
      });
    }

    print('$tag Fetching recommended events for user skills: $userSkills');

    return _eventsCollection
        .where('skills', arrayContainsAny: userSkills)
        .where('status', isEqualTo: 'published')
        .orderBy('startDate', descending: false)
        .snapshots()
        .map((snapshot) {
      print('$tag Received ${snapshot.docs.length} events from Firestore.');

      final events = snapshot.docs.map((doc) {
        final event = Event.fromFirestore(doc);
        print('$tag Loaded event: ${event.title}');
        return event;
      }).toList();

      // Sort events by relevance (number of matching skills)
      events.sort((a, b) {
        final aMatches = a.skills.where((skill) => userSkills.contains(skill)).length;
        final bMatches = b.skills.where((skill) => userSkills.contains(skill)).length;
        print('$tag Comparing "${a.title}" ($aMatches matches) with "${b.title}" ($bMatches matches)');
        return bMatches.compareTo(aMatches); // Descending order
      });

      print('$tag Sorted ${events.length} events by skill relevance.');
      return events;
    });
  }

  // Get event statistics
  Future<Map<String, int>> getEventStatistics() async {
    try {
      final snapshot = await _eventsCollection.get();
      final events = snapshot.docs.map((doc) => Event.fromFirestore(doc)).toList();

      return {
        'total': events.length,
        'published': events.where((e) => e.status == EventStatus.upcoming).length,
        'cancelled': events.where((e) => e.status == EventStatus.cancelled).length,
        'completed': events.where((e) => e.status == EventStatus.completed).length,
        'deactivated': events.where((e) => e.status == EventStatus.deactivated).length,
        'upcoming': events.where((e) => e.isUpcoming).length,
      };
    } catch (e) {
      debugPrint('Error getting event statistics: $e');
      rethrow;
    }
  }
}
