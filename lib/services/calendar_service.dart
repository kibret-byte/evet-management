import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/calendar_availability.dart';
import '../models/time_slot.dart';

class CalendarService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference get _availabilityCollection =>
      _firestore.collection('artist_availability');

  // Get availability for a specific artist and date range
  Future<List<CalendarAvailability>> getArtistAvailability({
    required String artistId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final query = await _availabilityCollection
          .where('artistId', isEqualTo: artistId)
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .orderBy('date')
          .get();

      return query.docs
          .map((doc) => CalendarAvailability.fromMap(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Error getting artist availability: $e');
      rethrow;
    }
  }

  // Add or update time slot for a specific date
  Future<void> addTimeSlot({
    required String artistId,
    required DateTime date,
    required TimeSlot timeSlot,
  }) async {
    try {
      final dateOnly = DateTime(date.year, date.month, date.day);
      final availabilityId = '${artistId}_${dateOnly.millisecondsSinceEpoch}';

      // Get existing availability for the date
      final existingDoc = await _availabilityCollection.doc(availabilityId).get();

      CalendarAvailability availability;

      if (existingDoc.exists) {
        // Update existing availability
        availability = CalendarAvailability.fromMap(existingDoc.data() as Map<String, dynamic>);

        // Check for overlaps
        if (availability.hasOverlap(timeSlot)) {
          throw Exception('Time slot overlaps with existing schedule');
        }

        // Add new time slot
        final updatedSlots = [...availability.timeSlots, timeSlot];
        updatedSlots.sort((a, b) => a.startTime.compareTo(b.startTime));

        availability = availability.copyWith(
          timeSlots: updatedSlots,
          updatedAt: DateTime.now(),
        );
      } else {
        // Create new availability
        availability = CalendarAvailability(
          id: availabilityId,
          artistId: artistId,
          date: dateOnly,
          timeSlots: [timeSlot],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
      }

      await _availabilityCollection.doc(availabilityId).set(availability.toMap());
    } catch (e) {
      debugPrint('Error adding time slot: $e');
      rethrow;
    }
  }

  // Update existing time slot
  Future<void> updateTimeSlot({
    required String artistId,
    required DateTime date,
    required String timeSlotId,
    required TimeSlot updatedTimeSlot,
  }) async {
    try {
      final dateOnly = DateTime(date.year, date.month, date.day);
      final availabilityId = '${artistId}_${dateOnly.millisecondsSinceEpoch}';

      final doc = await _availabilityCollection.doc(availabilityId).get();
      if (!doc.exists) {
        throw Exception('No availability found for this date');
      }

      final availability = CalendarAvailability.fromMap(doc.data() as Map<String, dynamic>);

      // Find and update the time slot
      final updatedSlots = availability.timeSlots.map((slot) {
        if (slot.id == timeSlotId) {
          return updatedTimeSlot;
        }
        return slot;
      }).toList();

      final updatedAvailability = availability.copyWith(
        timeSlots: updatedSlots,
        updatedAt: DateTime.now(),
      );

      await _availabilityCollection.doc(availabilityId).set(updatedAvailability.toMap());
    } catch (e) {
      debugPrint('Error updating time slot: $e');
      rethrow;
    }
  }

  // Delete time slot
  Future<void> deleteTimeSlot({
    required String artistId,
    required DateTime date,
    required String timeSlotId,
  }) async {
    try {
      final dateOnly = DateTime(date.year, date.month, date.day);
      final availabilityId = '${artistId}_${dateOnly.millisecondsSinceEpoch}';

      final doc = await _availabilityCollection.doc(availabilityId).get();
      if (!doc.exists) return;

      final availability = CalendarAvailability.fromMap(doc.data() as Map<String, dynamic>);

      // Remove the time slot
      final updatedSlots = availability.timeSlots
          .where((slot) => slot.id != timeSlotId)
          .toList();

      if (updatedSlots.isEmpty) {
        // Delete the entire availability document if no slots remain
        await _availabilityCollection.doc(availabilityId).delete();
      } else {
        final updatedAvailability = availability.copyWith(
          timeSlots: updatedSlots,
          updatedAt: DateTime.now(),
        );
        await _availabilityCollection.doc(availabilityId).set(updatedAvailability.toMap());
      }
    } catch (e) {
      debugPrint('Error deleting time slot: $e');
      rethrow;
    }
  }

  // Get availability for specific date
  Future<CalendarAvailability?> getAvailabilityForDate({
    required String artistId,
    required DateTime date,
  }) async {
    try {
      final dateOnly = DateTime(date.year, date.month, date.day);
      final availabilityId = '${artistId}_${dateOnly.millisecondsSinceEpoch}';

      final doc = await _availabilityCollection.doc(availabilityId).get();
      if (!doc.exists) return null;

      return CalendarAvailability.fromMap(doc.data() as Map<String, dynamic>);
    } catch (e) {
      debugPrint('Error getting availability for date: $e');
      return null;
    }
  }

  // Generate default time slots for a day (9 AM to 6 PM, 1-hour slots)
  List<TimeSlot> generateDefaultTimeSlots(DateTime date) {
    final slots = <TimeSlot>[];
    final startHour = 9; // 9 AM
    final endHour = 18; // 6 PM

    for (int hour = startHour; hour < endHour; hour++) {
      final startTime = DateTime(date.year, date.month, date.day, hour);
      final endTime = DateTime(date.year, date.month, date.day, hour + 1);

      slots.add(TimeSlot(
        id: '${date.millisecondsSinceEpoch}_$hour',
        startTime: startTime,
        endTime: endTime,
        status: TimeSlotStatus.available,
      ));
    }

    return slots;
  }
}
