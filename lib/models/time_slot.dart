import 'package:cloud_firestore/cloud_firestore.dart';

enum TimeSlotStatus {
  available,
  occupied,
  free,
}

class TimeSlot {
  final String id;
  final DateTime startTime;
  final DateTime endTime;
  final TimeSlotStatus status;
  final String? eventLocation;
  final String? eventDescription;
  final String? clientName;

  TimeSlot({
    required this.id,
    required this.startTime,
    required this.endTime,
    required this.status,
    this.eventLocation,
    this.eventDescription,
    this.clientName,
  });

  factory TimeSlot.fromMap(Map<String, dynamic> data) {
    return TimeSlot(
      id: data['id'] ?? '',
      startTime: (data['startTime'] as Timestamp).toDate(),
      endTime: (data['endTime'] as Timestamp).toDate(),
      status: TimeSlotStatus.values.firstWhere(
            (e) => e.toString() == 'TimeSlotStatus.${data['status']}',
        orElse: () => TimeSlotStatus.available,
      ),
      eventLocation: data['eventLocation'],
      eventDescription: data['eventDescription'],
      clientName: data['clientName'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': Timestamp.fromDate(endTime),
      'status': status.toString().split('.').last,
      'eventLocation': eventLocation,
      'eventDescription': eventDescription,
      'clientName': clientName,
    };
  }

  String get formattedTimeRange {
    final startHour = startTime.hour.toString().padLeft(2, '0');
    final startMinute = startTime.minute.toString().padLeft(2, '0');
    final endHour = endTime.hour.toString().padLeft(2, '0');
    final endMinute = endTime.minute.toString().padLeft(2, '0');
    return '$startHour:$startMinute - $endHour:$endMinute';
  }

  Duration get duration => endTime.difference(startTime);

  bool overlaps(TimeSlot other) {
    return startTime.isBefore(other.endTime) && endTime.isAfter(other.startTime);
  }

  TimeSlot copyWith({
    String? id,
    DateTime? startTime,
    DateTime? endTime,
    TimeSlotStatus? status,
    String? eventLocation,
    String? eventDescription,
    String? clientName,
  }) {
    return TimeSlot(
      id: id ?? this.id,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      status: status ?? this.status,
      eventLocation: eventLocation ?? this.eventLocation,
      eventDescription: eventDescription ?? this.eventDescription,
      clientName: clientName ?? this.clientName,
    );
  }
}
