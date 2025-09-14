import 'package:flutter/material.dart';
import '../models/calendar_availability.dart';
import '../models/time_slot.dart';
import '../services/calendar_service.dart';

class CalendarProvider extends ChangeNotifier {
  final CalendarService _calendarService = CalendarService();

  List<CalendarAvailability> _availabilities = [];
  bool _isLoading = false;
  String? _error;
  DateTime _selectedMonth = DateTime.now();
  DateTime? _selectedDate;

  // Getters
  List<CalendarAvailability> get availabilities => _availabilities;
  bool get isLoading => _isLoading;
  String? get error => _error;
  DateTime get selectedMonth => _selectedMonth;
  DateTime? get selectedDate => _selectedDate;

  /// Get today's date without time component
  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// Check if date is in the past
  bool isDateInPast(DateTime date) {
    final dateOnly = DateTime(date.year, date.month, date.day);
    return dateOnly.isBefore(_today);
  }

  /// Check if date is today
  bool isToday(DateTime date) {
    final dateOnly = DateTime(date.year, date.month, date.day);
    return dateOnly.isAtSameMomentAs(_today);
  }

  /// Check if date is in the future
  bool isDateInFuture(DateTime date) {
    final dateOnly = DateTime(date.year, date.month, date.day);
    return dateOnly.isAfter(_today);
  }

  /// Validate that a date is not in the past
  void validateDateNotInPast(DateTime date) {
    if (isDateInPast(date)) {
      throw Exception('Cannot perform operations on past dates');
    }
  }

  // Load availability for current month
  Future<void> loadAvailability(String artistId) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final startDate = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
      final endDate = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0);

      _availabilities = await _calendarService.getArtistAvailability(
        artistId: artistId,
        startDate: startDate,
        endDate: endDate,
      );

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
    }
  }

  /// Add time slot with validation
  Future<void> addTimeSlot({
    required String artistId,
    required DateTime date,
    required TimeSlot timeSlot,
  }) async {
    try {
      _error = null;
      validateDateNotInPast(date);

      await _calendarService.addTimeSlot(
        artistId: artistId,
        date: date,
        timeSlot: timeSlot,
      );

      // Reload availability
      await loadAvailability(artistId);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  /// Update time slot with validation
  Future<void> updateTimeSlot({
    required String artistId,
    required DateTime date,
    required String timeSlotId,
    required TimeSlot updatedTimeSlot,
  }) async {
    try {
      _error = null;
      validateDateNotInPast(date);

      await _calendarService.updateTimeSlot(
        artistId: artistId,
        date: date,
        timeSlotId: timeSlotId,
        updatedTimeSlot: updatedTimeSlot,
      );

      // Reload availability
      await loadAvailability(artistId);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  /// Delete time slot with validation
  Future<void> deleteTimeSlot({
    required String artistId,
    required DateTime date,
    required String timeSlotId,
  }) async {
    try {
      _error = null;
      validateDateNotInPast(date);

      await _calendarService.deleteTimeSlot(
        artistId: artistId,
        date: date,
        timeSlotId: timeSlotId,
      );

      // Reload availability
      await loadAvailability(artistId);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Change selected month
  void changeMonth(DateTime newMonth) {
    _selectedMonth = newMonth;
    notifyListeners();
  }

  // Set selected date
  void setSelectedDate(DateTime? date) {
    _selectedDate = date;
    notifyListeners();
  }

  // Get availability for specific date
  CalendarAvailability? getAvailabilityForDate(DateTime date) {
    final dateOnly = DateTime(date.year, date.month, date.day);
    return _availabilities.firstWhere(
          (availability) =>
      availability.date.year == dateOnly.year &&
          availability.date.month == dateOnly.month &&
          availability.date.day == dateOnly.day,
      orElse: () => CalendarAvailability(
        id: '',
        artistId: '',
        date: dateOnly,
        timeSlots: [],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
  }

  // Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }
}
