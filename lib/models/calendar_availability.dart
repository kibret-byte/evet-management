import 'package:cloud_firestore/cloud_firestore.dart';
import 'time_slot.dart';

class CalendarAvailability {
  final String id;
  final String artistId;
  final DateTime date;
  final DateTime? endDate;
  final List<TimeSlot> timeSlots;
  final DateTime createdAt;
  final DateTime updatedAt;

  CalendarAvailability({
    required this.id,
    required this.artistId,
    required this.date,
    this.endDate,
    required this.timeSlots,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CalendarAvailability.fromMap(Map<String, dynamic> data) {
    return CalendarAvailability(
      id: data['id'] ?? '',
      artistId: data['artistId'] ?? '',
      date: (data['date'] as Timestamp).toDate(),
      endDate: data['endDate'] != null ? (data['endDate'] as Timestamp).toDate() : null,
      timeSlots: (data['timeSlots'] as List<dynamic>?)
          ?.map((slot) => TimeSlot.fromMap(slot as Map<String, dynamic>))
          .toList() ?? [],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'artistId': artistId,
      'date': Timestamp.fromDate(date),
      'endDate': endDate != null ? Timestamp.fromDate(endDate!) : null,
      'timeSlots': timeSlots.map((slot) => slot.toMap()).toList(),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  // Get overall status for the day
  TimeSlotStatus get overallStatus {
    if (timeSlots.isEmpty) return TimeSlotStatus.available;

    final hasOccupied = timeSlots.any((slot) => slot.status == TimeSlotStatus.occupied);
    final hasAvailable = timeSlots.any((slot) => slot.status == TimeSlotStatus.available);

    if (hasOccupied && hasAvailable) {
      return TimeSlotStatus.occupied; // Mixed - show as occupied
    } else if (hasOccupied) {
      return TimeSlotStatus.occupied;
    } else {
      return TimeSlotStatus.available;
    }
  }

  // Get available time slots
  List<TimeSlot> get availableSlots =>
      timeSlots.where((slot) => slot.status == TimeSlotStatus.available).toList();

  // Get occupied time slots
  List<TimeSlot> get occupiedSlots =>
      timeSlots.where((slot) => slot.status == TimeSlotStatus.occupied).toList();

  // Check if a time slot overlaps with existing slots
  bool hasOverlap(TimeSlot newSlot) {
    return timeSlots.any((slot) => slot.overlaps(newSlot));
  }

  // Check if this availability represents a date range
  bool get isRange => endDate != null;

  // Get the start and end dates for range operations
  DateTime get startDate => date;
  DateTime? get rangeEndDate => endDate;

  // Check if a given date falls within this availability range
  bool containsDate(DateTime checkDate) {
    if (!isRange) {
      return date.year == checkDate.year && 
             date.month == checkDate.month && 
             date.day == checkDate.day;
    }
    return checkDate.isAfter(date.subtract(const Duration(days: 1))) && 
           checkDate.isBefore(endDate!.add(const Duration(days: 1)));
  }

  // Check if this availability overlaps with another date range
  bool overlapsWithRange(DateTime start, DateTime end) {
    if (!isRange) {
      return containsDate(start) || containsDate(end) || 
             (start.isBefore(date) && end.isAfter(date));
    }
    return (start.isBefore(endDate!) && end.isAfter(date));
  }

  CalendarAvailability copyWith({
    String? id,
    String? artistId,
    DateTime? date,
    DateTime? endDate,
    List<TimeSlot>? timeSlots,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CalendarAvailability(
      id: id ?? this.id,
      artistId: artistId ?? this.artistId,
      date: date ?? this.date,
      endDate: endDate ?? this.endDate,
      timeSlots: timeSlots ?? this.timeSlots,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
