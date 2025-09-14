import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

enum AvailabilityStatus { available, occupied }

class AvailabilityEvent {
  final String id;
  final DateTime date;
  final AvailabilityStatus status;
  final String? location;
  final String? eventName;
  final String? description;
  final DateTime createdAt;

  AvailabilityEvent({
    required this.id,
    required this.date,
    required this.status,
    this.location,
    this.eventName,
    this.description,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory AvailabilityEvent.fromMap(Map<String, dynamic> data) {
    return AvailabilityEvent(
      id: data['id'] ?? '',
      date: (data['date'] as Timestamp).toDate(),
      status: data['status'] == 'available'
          ? AvailabilityStatus.available
          : AvailabilityStatus.occupied,
      location: data['location'],
      eventName: data['eventName'],
      description: data['description'],
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': Timestamp.fromDate(date),
      'status': status == AvailabilityStatus.available ? 'available' : 'occupied',
      'location': location,
      'eventName': eventName,
      'description': description,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  AvailabilityEvent copyWith({
    String? id,
    DateTime? date,
    AvailabilityStatus? status,
    String? location,
    String? eventName,
    String? description,
    DateTime? createdAt,
  }) {
    return AvailabilityEvent(
      id: id ?? this.id,
      date: date ?? this.date,
      status: status ?? this.status,
      location: location ?? this.location,
      eventName: eventName ?? this.eventName,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'AvailabilityEvent(id: $id, date: $date, status: $status, location: $location, eventName: $eventName)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AvailabilityEvent &&
        other.id == id &&
        other.date == date &&
        other.status == status;
  }

  @override
  int get hashCode {
    return id.hashCode ^ date.hashCode ^ status.hashCode;
  }
}

class AvailabilityService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection references
  CollectionReference get _availabilityCollection =>
      _firestore.collection('artistAvailability');

  // Get availability events for an artist (real-time stream)
  Stream<List<AvailabilityEvent>> getAvailabilityEvents(String artistId) {
    return _availabilityCollection
        .doc(artistId)
        .collection('events')
        .orderBy('date')
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => AvailabilityEvent.fromMap({
      'id': doc.id,
      ...doc.data() as Map<String, dynamic>,
    }))
        .toList());
  }

  // Get availability events for a specific date range
  Future<List<AvailabilityEvent>> getAvailabilityForDateRange(
      String artistId,
      DateTime startDate,
      DateTime endDate,
      ) async {
    try {
      debugPrint('Getting availability for artist $artistId from $startDate to $endDate');

      final snapshot = await _availabilityCollection
          .doc(artistId)
          .collection('events')
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .orderBy('date')
          .get();

      final events = snapshot.docs
          .map((doc) => AvailabilityEvent.fromMap({
        'id': doc.id,
        ...doc.data(),
      }))
          .toList();

      debugPrint('Found ${events.length} availability events for artist $artistId');
      return events;
    } catch (e) {
      debugPrint('Error getting availability for date range: $e');
      rethrow;
    }
  }

  // Get availability for a specific date
  Future<List<AvailabilityEvent>> getAvailabilityForDate(
      String artistId,
      DateTime date,
      ) async {
    try {
      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final snapshot = await _availabilityCollection
          .doc(artistId)
          .collection('events')
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('date', isLessThan: Timestamp.fromDate(endOfDay))
          .get();

      return snapshot.docs
          .map((doc) => AvailabilityEvent.fromMap({
        'id': doc.id,
        ...doc.data(),
      }))
          .toList();
    } catch (e) {
      debugPrint('Error getting availability for date: $e');
      rethrow;
    }
  }

  // Add or update availability event
  Future<void> setAvailability(String artistId, AvailabilityEvent event) async {
    try {
      debugPrint('Setting availability for artist $artistId: ${event.toString()}');

      final eventId = event.id.isEmpty
          ? '${event.date.millisecondsSinceEpoch}'
          : event.id;

      final eventWithId = event.copyWith(id: eventId);

      await _availabilityCollection
          .doc(artistId)
          .collection('events')
          .doc(eventId)
          .set(eventWithId.toMap());

      debugPrint('Availability set successfully for artist $artistId on ${event.date}');
    } catch (e) {
      debugPrint('Error setting availability: $e');
      rethrow;
    }
  }

  // Remove availability event
  Future<void> removeAvailability(String artistId, String eventId) async {
    try {
      debugPrint('Removing availability for artist $artistId, event $eventId');

      await _availabilityCollection
          .doc(artistId)
          .collection('events')
          .doc(eventId)
          .delete();

      debugPrint('Availability removed successfully for artist $artistId, event $eventId');
    } catch (e) {
      debugPrint('Error removing availability: $e');
      rethrow;
    }
  }

  // Get available artists for a specific date
  Future<List<String>> getAvailableArtists(DateTime date) async {
    try {
      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      debugPrint('Getting available artists for date: $date');

      // Get all artists who have marked themselves as available on this date
      final availableQuery = await _firestore
          .collectionGroup('events')
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('date', isLessThan: Timestamp.fromDate(endOfDay))
          .where('status', isEqualTo: 'available')
          .get();

      // Get all artists who have marked themselves as occupied on this date
      final occupiedQuery = await _firestore
          .collectionGroup('events')
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('date', isLessThan: Timestamp.fromDate(endOfDay))
          .where('status', isEqualTo: 'occupied')
          .get();

      final availableArtists = availableQuery.docs
          .map((doc) => doc.reference.parent.parent!.id)
          .toSet();

      final occupiedArtists = occupiedQuery.docs
          .map((doc) => doc.reference.parent.parent!.id)
          .toSet();

      // Return artists who are explicitly available and not occupied
      final result = availableArtists.difference(occupiedArtists).toList();
      debugPrint('Found ${result.length} available artists for date: $date');

      return result;
    } catch (e) {
      debugPrint('Error getting available artists: $e');
      rethrow;
    }
  }

  // Get occupied artists with their event details for a specific date
  Future<Map<String, AvailabilityEvent>> getOccupiedArtists(DateTime date) async {
    try {
      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      debugPrint('Getting occupied artists for date: $date');

      final snapshot = await _firestore
          .collectionGroup('events')
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('date', isLessThan: Timestamp.fromDate(endOfDay))
          .where('status', isEqualTo: 'occupied')
          .get();

      final Map<String, AvailabilityEvent> occupiedArtists = {};

      for (var doc in snapshot.docs) {
        final artistId = doc.reference.parent.parent!.id;
        final event = AvailabilityEvent.fromMap({
          'id': doc.id,
          ...doc.data() as Map<String, dynamic>,
        });
        occupiedArtists[artistId] = event;
      }

      debugPrint('Found ${occupiedArtists.length} occupied artists for date: $date');
      return occupiedArtists;
    } catch (e) {
      debugPrint('Error getting occupied artists: $e');
      rethrow;
    }
  }

  // Bulk update availability (useful for recurring events)
  Future<void> bulkSetAvailability(
      String artistId,
      List<AvailabilityEvent> events,
      ) async {
    try {
      debugPrint('Bulk setting availability for artist $artistId: ${events.length} events');

      final batch = _firestore.batch();
      final collectionRef = _availabilityCollection
          .doc(artistId)
          .collection('events');

      for (var event in events) {
        final eventId = event.id.isEmpty
            ? '${event.date.millisecondsSinceEpoch}'
            : event.id;

        final eventWithId = event.copyWith(id: eventId);
        batch.set(collectionRef.doc(eventId), eventWithId.toMap());
      }

      await batch.commit();
      debugPrint('Bulk availability set successfully for artist $artistId');
    } catch (e) {
      debugPrint('Error bulk setting availability: $e');
      rethrow;
    }
  }

  // Clear all availability for an artist
  Future<void> clearAllAvailability(String artistId) async {
    try {
      debugPrint('Clearing all availability for artist $artistId');

      final snapshot = await _availabilityCollection
          .doc(artistId)
          .collection('events')
          .get();

      final batch = _firestore.batch();
      for (var doc in snapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      debugPrint('All availability cleared for artist $artistId');
    } catch (e) {
      debugPrint('Error clearing all availability: $e');
      rethrow;
    }
  }

  // Get availability statistics for an artist
  Future<Map<String, int>> getAvailabilityStats(String artistId) async {
    try {
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);
      final endOfMonth = DateTime(now.year, now.month + 1, 0);

      final snapshot = await _availabilityCollection
          .doc(artistId)
          .collection('events')
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
          .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endOfMonth))
          .get();

      int availableDays = 0;
      int occupiedDays = 0;

      for (var doc in snapshot.docs) {
        final data = doc.data();
        if (data['status'] == 'available') {
          availableDays++;
        } else if (data['status'] == 'occupied') {
          occupiedDays++;
        }
      }

      return {
        'availableDays': availableDays,
        'occupiedDays': occupiedDays,
        'totalDays': availableDays + occupiedDays,
      };
    } catch (e) {
      debugPrint('Error getting availability stats: $e');
      return {
        'availableDays': 0,
        'occupiedDays': 0,
        'totalDays': 0,
      };
    }
  }

  // Check if artist is available on a specific date
  Future<bool> isArtistAvailable(String artistId, DateTime date) async {
    try {
      final events = await getAvailabilityForDate(artistId, date);

      // If no events, assume not available (neutral state)
      if (events.isEmpty) return false;

      // Check if any event is marked as occupied
      final hasOccupiedEvent = events.any((event) =>
      event.status == AvailabilityStatus.occupied);

      if (hasOccupiedEvent) return false;

      // Check if any event is marked as available
      final hasAvailableEvent = events.any((event) =>
      event.status == AvailabilityStatus.available);

      return hasAvailableEvent;
    } catch (e) {
      debugPrint('Error checking if artist is available: $e');
      return false;
    }
  }

  // Get upcoming events for an artist
  Future<List<AvailabilityEvent>> getUpcomingEvents(
      String artistId, {
        int limit = 10,
      }) async {
    try {
      final now = DateTime.now();

      final snapshot = await _availabilityCollection
          .doc(artistId)
          .collection('events')
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(now))
          .where('status', isEqualTo: 'occupied')
          .orderBy('date')
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => AvailabilityEvent.fromMap({
        'id': doc.id,
        ...doc.data(),
      }))
          .toList();
    } catch (e) {
      debugPrint('Error getting upcoming events: $e');
      return [];
    }
  }

  // Search available artists by location and date
  Future<List<String>> searchAvailableArtistsByLocation(
      DateTime date,
      String location,
      ) async {
    try {
      final availableArtists = await getAvailableArtists(date);

      // This is a simplified search - in a real app, you might want to
      // store artist locations separately and do more sophisticated matching
      final List<String> matchingArtists = [];

      for (String artistId in availableArtists) {
        // You could add location-based filtering here
        // For now, we'll return all available artists
        matchingArtists.add(artistId);
      }

      return matchingArtists;
    } catch (e) {
      debugPrint('Error searching available artists by location: $e');
      return [];
    }
  }

  // Export availability data (for backup or analysis)
  Future<List<Map<String, dynamic>>> exportAvailabilityData(String artistId) async {
    try {
      final snapshot = await _availabilityCollection
          .doc(artistId)
          .collection('events')
          .orderBy('date')
          .get();

      return snapshot.docs
          .map((doc) => {
        'id': doc.id,
        ...doc.data(),
      })
          .toList();
    } catch (e) {
      debugPrint('Error exporting availability data: $e');
      return [];
    }
  }

  // Import availability data (for restore or migration)
  Future<void> importAvailabilityData(
      String artistId,
      List<Map<String, dynamic>> data,
      ) async {
    try {
      final batch = _firestore.batch();
      final collectionRef = _availabilityCollection
          .doc(artistId)
          .collection('events');

      for (var eventData in data) {
        final docRef = collectionRef.doc(eventData['id']);
        batch.set(docRef, eventData);
      }

      await batch.commit();
      debugPrint('Availability data imported successfully for artist $artistId');
    } catch (e) {
      debugPrint('Error importing availability data: $e');
      rethrow;
    }
  }
}
