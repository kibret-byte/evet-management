import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../../models/calendar_availability.dart';
import '../../../models/time_slot.dart';
import '../../../providers/calendar_provider.dart';
import '../../../providers/auth_provider.dart';

class FixedArtistCalendarScreen extends StatefulWidget {
  final String? userId; // Optional userId parameter
  final bool isReadOnly; // Whether the calendar is read-only (for viewing other users)

  const FixedArtistCalendarScreen({
    super.key,
    this.userId,
    this.isReadOnly = false,
  });

  @override
  State<FixedArtistCalendarScreen> createState() => _FixedArtistCalendarScreenState();
}

class _FixedArtistCalendarScreenState extends State<FixedArtistCalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  String? _effectiveUserId;

  /// Get today's date without time component
  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    _selectedDay = DateTime.now();

    // Determine the effective user ID
    _effectiveUserId = widget.userId ?? context.read<AuthProviderAuth>().user?.uid;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCalendarData();
    });
  }

  /// Load calendar data for the current user
  void _loadCalendarData() {
    if (_effectiveUserId != null) {
      context.read<CalendarProvider>().loadAvailability(_effectiveUserId!);
    }
  }

  /// Check if a date can be selected for editing
  bool _canSelectDate(DateTime date) {
    final calendarProvider = context.read<CalendarProvider>();
    return !calendarProvider.isDateInPast(date) || !_canEdit;
  }

  /// Handle date selection with validation
  void _handleDateSelection(DateTime selectedDay, DateTime focusedDay) {
    if (_canSelectDate(selectedDay)) {
      setState(() {
        _selectedDay = selectedDay;
        _focusedDay = focusedDay;
      });
      context.read<CalendarProvider>().setSelectedDate(selectedDay);
    } else {
      _showPastDateError();
    }
  }

  /// Show error message for past date selection
  void _showPastDateError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Cannot select past dates'),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 2),
      ),
    );
  }

  bool get _isOwnCalendar {
    final currentUserId = context.read<AuthProviderAuth>().user?.uid;
    return currentUserId == _effectiveUserId;
  }

  bool get _canEdit {
    return _isOwnCalendar && !widget.isReadOnly;
  }

  @override
  Widget build(BuildContext context) {
    // If used as a tab, don't show app bar
    final showAppBar = widget.userId == null;

    final body = Consumer<CalendarProvider>(
      builder: (context, calendarProvider, child) {
        if (calendarProvider.isLoading) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Loading calendar...'),
              ],
            ),
          );
        }

        if (calendarProvider.error != null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  const Text(
                    'Error Loading Calendar',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    calendarProvider.error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () {
                      calendarProvider.clearError();
                      _loadCalendarData();
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        // Single scrollable page
        return SingleChildScrollView(
          child: Column(
            children: [
              // Calendar section
              _buildCalendar(calendarProvider),
              const Divider(height: 1),
              // Selected day details section
              _buildSelectedDayDetails(calendarProvider),
            ],
          ),
        );
      },
    );

    if (!showAppBar) {
      // Used as a tab - return body without scaffold
      return Stack(
        children: [
          body,
          if (_canEdit && _selectedDay != null && _canSelectDate(_selectedDay!))
            Positioned(
              bottom: 16,
              right: 16,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FloatingActionButton(
                    onPressed: () => _showDateRangeDialog(),
                    backgroundColor: Colors.orange,
                    heroTag: 'dateRange',
                    child: const Icon(Icons.date_range),
                  ),
                  const SizedBox(height: 8),
                  FloatingActionButton(
                    onPressed: () => _showAddTimeSlotDialog(_selectedDay!),
                    backgroundColor: Theme.of(context).primaryColor,
                    heroTag: 'addSlot',
                    child: const Icon(Icons.add),
                  ),
                ],
              ),
            ),
        ],
      );
    }

    // Used as standalone screen
    return Scaffold(
      appBar: AppBar(
        title: Text(_isOwnCalendar ? 'My Calendar' : 'Calendar'),
        elevation: 0,
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: _showLegend,
            tooltip: 'Show Legend',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadCalendarData,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: body,
      floatingActionButton: _canEdit && _selectedDay != null && _canSelectDate(_selectedDay!)
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FloatingActionButton(
                  onPressed: () => _showDateRangeDialog(),
                  backgroundColor: Colors.orange,
                  heroTag: 'dateRangeStandalone',
                  child: const Icon(Icons.date_range),
                ),
                const SizedBox(height: 8),
                FloatingActionButton(
                  onPressed: () => _showAddTimeSlotDialog(_selectedDay!),
                  backgroundColor: Theme.of(context).primaryColor,
                  heroTag: 'addSlotStandalone',
                  child: const Icon(Icons.add),
                ),
              ],
            )
          : null,
    );
  }

  Widget _buildCalendar(CalendarProvider calendarProvider) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TableCalendar<CalendarAvailability>(
        firstDay: _today.subtract(const Duration(days: 30)),
        lastDay: DateTime.utc(2030, 12, 31),
        focusedDay: _focusedDay,
        selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
        calendarFormat: CalendarFormat.month,
        eventLoader: (day) {
          final availability = calendarProvider.getAvailabilityForDate(day);
          return availability != null && availability.timeSlots.isNotEmpty ? [availability] : [];
        },
        startingDayOfWeek: StartingDayOfWeek.monday,
        enabledDayPredicate: (day) {
          return !calendarProvider.isDateInPast(day) || !_canEdit;
        },
        headerStyle: HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          titleTextStyle: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
          leftChevronIcon: const Icon(Icons.chevron_left, color: Colors.grey),
          rightChevronIcon: const Icon(Icons.chevron_right, color: Colors.grey),
        ),
        calendarStyle: CalendarStyle(
          outsideDaysVisible: false,
          weekendTextStyle: const TextStyle(color: Colors.red),
          disabledTextStyle: TextStyle(color: Colors.grey.shade300),
          markerDecoration: const BoxDecoration(
            color: Colors.transparent,
          ),
          cellMargin: const EdgeInsets.all(4),
        ),
        onDaySelected: (selectedDay, focusedDay) {
          _handleDateSelection(selectedDay, focusedDay);
        },
        onPageChanged: (focusedDay) {
          setState(() {
            _focusedDay = focusedDay;
          });
          calendarProvider.changeMonth(focusedDay);
          _loadCalendarData();
        },
        calendarBuilders: CalendarBuilders(
          defaultBuilder: (context, day, focusedDay) {
            return _buildDayCell(day, calendarProvider);
          },
          selectedBuilder: (context, day, focusedDay) {
            return _buildDayCell(day, calendarProvider, isSelected: true);
          },
          todayBuilder: (context, day, focusedDay) {
            return _buildDayCell(day, calendarProvider, isToday: true);
          },
          disabledBuilder: (context, day, focusedDay) {
            return _buildDayCell(day, calendarProvider, isDisabled: true);
          },
        ),
      ),
    );
  }

  Widget _buildDayCell(DateTime day, CalendarProvider calendarProvider,
      {bool isSelected = false, bool isToday = false, bool isDisabled = false}) {
    final availability = calendarProvider.getAvailabilityForDate(day);
    Color backgroundColor = Colors.transparent;
    Color textColor = isDisabled ? Colors.grey.shade300 : Colors.black;
    Color borderColor = Colors.transparent;
    bool isRangeStart = false;
    bool isRangeEnd = false;
    bool isInRange = false;

    if (!isDisabled && availability != null && availability.timeSlots.isNotEmpty) {
      final overallStatus = availability.overallStatus;
      switch (overallStatus) {
        case TimeSlotStatus.available:
          backgroundColor = Colors.green.withOpacity(0.2);
          borderColor = Colors.green.withOpacity(0.5);
          break;
        case TimeSlotStatus.occupied:
          backgroundColor = Colors.red.withOpacity(0.2);
          borderColor = Colors.red.withOpacity(0.5);
          break;
        case TimeSlotStatus.free:
          backgroundColor = Colors.orange.withOpacity(0.2);
          borderColor = Colors.orange.withOpacity(0.5);
          break;
      }

      // Check if this day is part of a range
      final allAvailabilities = calendarProvider.availabilities;
      for (final avail in allAvailabilities) {
        if (avail.isRange && avail.containsDate(day)) {
          isInRange = true;
          if (avail.startDate.year == day.year && 
              avail.startDate.month == day.month && 
              avail.startDate.day == day.day) {
            isRangeStart = true;
          }
          if (avail.rangeEndDate != null &&
              avail.rangeEndDate!.year == day.year && 
              avail.rangeEndDate!.month == day.month && 
              avail.rangeEndDate!.day == day.day) {
            isRangeEnd = true;
          }
          break;
        }
      }
    }

    if (isSelected && !isDisabled) {
      backgroundColor = Theme.of(context).primaryColor;
      textColor = Colors.white;
      borderColor = Theme.of(context).primaryColor;
    } else if (isToday && !isDisabled) {
      borderColor = Theme.of(context).primaryColor;
      if (backgroundColor == Colors.transparent) {
        backgroundColor = Theme.of(context).primaryColor.withOpacity(0.1);
      }
    }

    return Container(
      margin: const EdgeInsets.all(2.0),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(color: borderColor, width: isToday || isSelected ? 2 : 1),
      ),
      child: Stack(
        children: [
          Center(
            child: Text(
              '${day.day}',
              style: TextStyle(
                color: textColor,
                fontWeight: isSelected || isToday ? FontWeight.bold : FontWeight.normal,
                fontSize: 16,
              ),
            ),
          ),
          if (!isDisabled && availability != null && availability.timeSlots.isNotEmpty)
            Positioned(
              bottom: 2,
              right: 2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white.withOpacity(0.9) : Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${availability.timeSlots.length}',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? Colors.black : Colors.white,
                  ),
                ),
              ),
            ),
          // Range indicators
          if (isRangeStart)
            Positioned(
              top: 2,
              left: 2,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: Colors.blue,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          if (isRangeEnd)
            Positioned(
              top: 2,
              right: 2,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: Colors.blue,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          if (isInRange && !isRangeStart && !isRangeEnd)
            Positioned(
              top: 2,
              left: 0,
              right: 0,
              child: Container(
                height: 2,
                color: Colors.blue.withOpacity(0.5),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSelectedDayDetails(CalendarProvider calendarProvider) {
    if (_selectedDay == null) {
      return Container(
        padding: const EdgeInsets.all(32.0),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.calendar_today,
                size: 64,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 16),
              Text(
                'Select a Date',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Choose a date from the calendar above to view ${_isOwnCalendar ? 'or manage your' : 'the'} schedule',
                style: TextStyle(
                  color: Colors.grey.shade500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    if (_canEdit && calendarProvider.isDateInPast(_selectedDay!)) {
      return Container(
        padding: const EdgeInsets.all(32.0),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.history,
                size: 64,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 16),
              Text(
                'Past Date',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'You can only update availability for today and future dates',
                style: TextStyle(
                  color: Colors.grey.shade500,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _selectedDay = DateTime.now();
                    _focusedDay = DateTime.now();
                  });
                  calendarProvider.setSelectedDate(DateTime.now());
                },
                child: const Text('Go to Today'),
              ),
            ],
          ),
        ),
      );
    }

    final availability = calendarProvider.getAvailabilityForDate(_selectedDay!);

    return Container(
      color: Colors.grey.shade50,
      child: Column(
        children: [
          _buildDateHeader(),
          availability == null || availability.timeSlots.isEmpty
              ? _buildEmptySchedule()
              : _buildScheduleList(availability),
        ],
      ),
    );
  }

  Widget _buildDateHeader() {
    final isToday = isSameDay(_selectedDay!, DateTime.now());
    final dayName = _getDayName(_selectedDay!.weekday);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        '$dayName, ${_selectedDay!.day}/${_selectedDay!.month}/${_selectedDay!.year}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isToday) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Theme.of(context).primaryColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Today',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Consumer<CalendarProvider>(
                  builder: (context, provider, child) {
                    final availability = provider.getAvailabilityForDate(_selectedDay!);
                    final slotCount = availability?.timeSlots.length ?? 0;
                    return Text(
                      slotCount == 0
                          ? 'No schedule set'
                          : '$slotCount time slot${slotCount == 1 ? '' : 's'}',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 14,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          if (_canEdit && !context.read<CalendarProvider>().isDateInPast(_selectedDay!))
            ElevatedButton.icon(
              onPressed: () => _showAddTimeSlotDialog(_selectedDay!),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Slot'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptySchedule() {
    return Container(
      padding: const EdgeInsets.all(32.0),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.schedule,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'No Schedule Set',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _canEdit
                  ? 'Create your first time slot to start managing your availability for this day'
                  : 'No availability set for this day',
              style: TextStyle(
                color: Colors.grey.shade500,
              ),
              textAlign: TextAlign.center,
            ),
            if (_canEdit) ...[
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => _showAddTimeSlotDialog(_selectedDay!),
                icon: const Icon(Icons.add),
                label: const Text('Create Time Slot'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildScheduleList(CalendarAvailability availability) {
    // Sort time slots by start time
    final sortedSlots = List<TimeSlot>.from(availability.timeSlots)
      ..sort((a, b) => a.startTime.compareTo(b.startTime));

    // Check if this day is part of a range
    final calendarProvider = context.read<CalendarProvider>();
    final allAvailabilities = calendarProvider.availabilities;
    CalendarAvailability? rangeAvailability;
    
    for (final avail in allAvailabilities) {
      if (avail.isRange && avail.containsDate(_selectedDay!)) {
        rangeAvailability = avail;
        break;
      }
    }

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Show range information if this day is part of a range
          if (rangeAvailability != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                border: Border.all(color: Colors.blue.withOpacity(0.3)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.date_range, color: Colors.blue, size: 20),
                      const SizedBox(width: 8),
                      const Text(
                        'Date Range',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${rangeAvailability.startDate.day}/${rangeAvailability.startDate.month}/${rangeAvailability.startDate.year} - ${rangeAvailability.rangeEndDate!.day}/${rangeAvailability.rangeEndDate!.month}/${rangeAvailability.rangeEndDate!.year}',
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.blue,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'This day is part of a ${rangeAvailability.rangeEndDate!.difference(rangeAvailability.startDate).inDays + 1}-day range',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          // Time slots
          ...sortedSlots.map((timeSlot) => Padding(
            padding: const EdgeInsets.only(bottom: 12.0),
            child: _buildTimeSlotCard(timeSlot, _selectedDay!),
          )).toList(),
        ],
      ),
    );
  }

  Widget _buildTimeSlotCard(TimeSlot timeSlot, DateTime date) {
    Color statusColor;
    IconData statusIcon;
    String statusText;
    Color cardColor;

    switch (timeSlot.status) {
      case TimeSlotStatus.available:
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        statusText = 'Available';
        cardColor = Colors.green.shade50;
        break;
      case TimeSlotStatus.occupied:
        statusColor = Colors.red;
        statusIcon = Icons.cancel;
        statusText = 'Occupied';
        cardColor = Colors.red.shade50;
        break;
      case TimeSlotStatus.free:
        statusColor = Colors.orange;
        statusIcon = Icons.pause_circle;
        statusText = 'Break';
        cardColor = Colors.orange.shade50;
        break;
    }

    return Card(
      elevation: 2,
      color: cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: statusColor.withOpacity(0.3), width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(statusIcon, color: statusColor, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        timeSlot.formattedTimeRange,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          statusText,
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_canEdit)
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      switch (value) {
                        case 'edit':
                          _showEditTimeSlotDialog(date, timeSlot);
                          break;
                        case 'delete':
                          _showDeleteConfirmation(date, timeSlot);
                          break;
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit, size: 18, color: Colors.blue),
                            SizedBox(width: 8),
                            Text('Edit'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete, size: 18, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Delete', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                    ],
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.8),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.more_vert, size: 18),
                    ),
                  ),
              ],
            ),

            if (timeSlot.eventLocation != null ||
                timeSlot.eventDescription != null ||
                timeSlot.clientName != null) ...[
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),
            ],

            if (timeSlot.eventLocation != null) ...[
              Row(
                children: [
                  Icon(Icons.location_on, size: 16, color: Colors.grey.shade600),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      timeSlot.eventLocation!,
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],

            if (timeSlot.clientName != null) ...[
              Row(
                children: [
                  Icon(Icons.person, size: 16, color: Colors.grey.shade600),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      timeSlot.clientName!,
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],

            if (timeSlot.eventDescription != null) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.description, size: 16, color: Colors.grey.shade600),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      timeSlot.eventDescription!,
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // Rest of the methods remain the same but with _canEdit checks...
  void _showAddTimeSlotDialog(DateTime date) {
    if (!_canEdit) return;
    _showTimeSlotDialog(date, null);
  }

  void _showEditTimeSlotDialog(DateTime date, TimeSlot timeSlot) {
    if (!_canEdit) return;
    _showTimeSlotDialog(date, timeSlot);
  }

  void _showTimeSlotDialog(DateTime date, TimeSlot? existingTimeSlot) {
    if (!_canEdit) return;

    final isEditing = existingTimeSlot != null;

    TimeOfDay startTime = existingTimeSlot != null
        ? TimeOfDay.fromDateTime(existingTimeSlot.startTime)
        : const TimeOfDay(hour: 9, minute: 0);
    TimeOfDay endTime = existingTimeSlot != null
        ? TimeOfDay.fromDateTime(existingTimeSlot.endTime)
        : const TimeOfDay(hour: 10, minute: 0);

    TimeSlotStatus selectedStatus = existingTimeSlot?.status ?? TimeSlotStatus.available;
    final locationController = TextEditingController(text: existingTimeSlot?.eventLocation ?? '');
    final descriptionController = TextEditingController(text: existingTimeSlot?.eventDescription ?? '');
    final clientController = TextEditingController(text: existingTimeSlot?.clientName ?? '');

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Row(
            children: [
              Icon(
                isEditing ? Icons.edit : Icons.add,
                color: Theme.of(context).primaryColor,
              ),
              const SizedBox(width: 8),
              Text(isEditing ? 'Edit Time Slot' : 'Add Time Slot'),
            ],
          ),
          content: SingleChildScrollView(
            child: SizedBox(
              width: MediaQuery.of(context).size.width * 0.9,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Date display
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today, size: 16),
                        const SizedBox(width: 8),
                        Text(
                          '${_getDayName(date.weekday)}, ${date.day}/${date.month}/${date.year}',
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Time Selection
                  const Text(
                    'Time Range',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final time = await showTimePicker(
                              context: context,
                              initialTime: startTime,
                            );
                            if (time != null) {
                              setState(() {
                                startTime = time;
                                if (endTime.hour < startTime.hour ||
                                    (endTime.hour == startTime.hour && endTime.minute <= startTime.minute)) {
                                  endTime = TimeOfDay(
                                    hour: startTime.hour + 1,
                                    minute: startTime.minute,
                                  );
                                }
                              });
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Start Time',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  startTime.format(context),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final time = await showTimePicker(
                              context: context,
                              initialTime: endTime,
                            );
                            if (time != null) {
                              setState(() {
                                endTime = time;
                              });
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'End Time',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  endTime.format(context),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Status Selection
                  const Text(
                    'Status',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: TimeSlotStatus.values.map((status) {
                        String label;
                        IconData icon;
                        Color color;
                        String description;

                        switch (status) {
                          case TimeSlotStatus.available:
                            label = 'Available';
                            icon = Icons.check_circle;
                            color = Colors.green;
                            description = 'Open for bookings';
                            break;
                          case TimeSlotStatus.occupied:
                            label = 'Occupied';
                            icon = Icons.cancel;
                            color = Colors.red;
                            description = 'Busy with event/appointment';
                            break;
                          case TimeSlotStatus.free:
                            label = 'Break';
                            icon = Icons.pause_circle;
                            color = Colors.orange;
                            description = 'Personal time/break';
                            break;
                        }

                        return RadioListTile<TimeSlotStatus>(
                          title: Row(
                            children: [
                              Icon(icon, color: color, size: 20),
                              const SizedBox(width: 8),
                              Text(label),
                            ],
                          ),
                          subtitle: Text(
                            description,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          value: status,
                          groupValue: selectedStatus,
                          onChanged: (value) {
                            setState(() {
                              selectedStatus = value!;
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ),

                  if (selectedStatus == TimeSlotStatus.occupied) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'Event Details',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: locationController,
                      decoration: InputDecoration(
                        labelText: 'Event Location *',
                        hintText: 'e.g., Concert Hall, Verona',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        prefixIcon: const Icon(Icons.location_on),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: clientController,
                      decoration: InputDecoration(
                        labelText: 'Client/Organizer Name',
                        hintText: 'Name of the client or event organizer',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        prefixIcon: const Icon(Icons.person),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descriptionController,
                      decoration: InputDecoration(
                        labelText: 'Event Description',
                        hintText: 'Additional details about the event',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        prefixIcon: const Icon(Icons.description),
                      ),
                      maxLines: 3,
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (selectedStatus == TimeSlotStatus.occupied &&
                    locationController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Event location is required for occupied slots'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                _saveTimeSlot(
                  date: date,
                  existingTimeSlot: existingTimeSlot,
                  startTime: startTime,
                  endTime: endTime,
                  status: selectedStatus,
                  location: locationController.text.trim(),
                  description: descriptionController.text.trim(),
                  clientName: clientController.text.trim(),
                );
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
              ),
              child: Text(isEditing ? 'Update' : 'Add'),
            ),
          ],
        ),
      ),
    );
  }

  void _saveTimeSlot({
    required DateTime date,
    TimeSlot? existingTimeSlot,
    required TimeOfDay startTime,
    required TimeOfDay endTime,
    required TimeSlotStatus status,
    required String location,
    required String description,
    required String clientName,
  }) {
    if (!_canEdit || _effectiveUserId == null) return;

    final startDateTime = DateTime(
      date.year,
      date.month,
      date.day,
      startTime.hour,
      startTime.minute,
    );

    final endDateTime = DateTime(
      date.year,
      date.month,
      date.day,
      endTime.hour,
      endTime.minute,
    );

    if (endDateTime.isBefore(startDateTime) || endDateTime.isAtSameMomentAs(startDateTime)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('End time must be after start time'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final timeSlot = TimeSlot(
      id: existingTimeSlot?.id ?? '${date.millisecondsSinceEpoch}_${startDateTime.millisecondsSinceEpoch}',
      startTime: startDateTime,
      endTime: endDateTime,
      status: status,
      eventLocation: location.isEmpty ? null : location,
      eventDescription: description.isEmpty ? null : description,
      clientName: clientName.isEmpty ? null : clientName,
    );

    final calendarProvider = context.read<CalendarProvider>();

    if (existingTimeSlot != null) {
      calendarProvider.updateTimeSlot(
        artistId: _effectiveUserId!,
        date: date,
        timeSlotId: existingTimeSlot.id,
        updatedTimeSlot: timeSlot,
      ).then((_) {
        if (calendarProvider.error == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Time slot updated successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      });
    } else {
      calendarProvider.addTimeSlot(
        artistId: _effectiveUserId!,
        date: date,
        timeSlot: timeSlot,
      ).then((_) {
        if (calendarProvider.error == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Time slot added successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      });
    }
  }

  void _showDeleteConfirmation(DateTime date, TimeSlot timeSlot) {
    if (!_canEdit) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning, color: Colors.red),
            SizedBox(width: 8),
            Text('Delete Time Slot'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Are you sure you want to delete this time slot?'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    timeSlot.formattedTimeRange,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  if (timeSlot.eventLocation != null) ...[
                    const SizedBox(height: 4),
                    Text('📍 ${timeSlot.eventLocation}'),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'This action cannot be undone.',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (_effectiveUserId != null) {
                context.read<CalendarProvider>().deleteTimeSlot(
                  artistId: _effectiveUserId!,
                  date: date,
                  timeSlotId: timeSlot.id,
                ).then((_) {
                  final provider = context.read<CalendarProvider>();
                  if (provider.error == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Time slot deleted successfully'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                });
              }
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showLegend() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.info_outline),
            SizedBox(width: 8),
            Text('Calendar Legend'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildLegendItem(
              Colors.green.withOpacity(0.2),
              'Available',
              'Open for bookings',
              Icons.check_circle,
              Colors.green,
            ),
            const SizedBox(height: 12),
            _buildLegendItem(
              Colors.red.withOpacity(0.2),
              'Occupied',
              'Busy with events',
              Icons.cancel,
              Colors.red,
            ),
            const SizedBox(height: 12),
            _buildLegendItem(
              Colors.orange.withOpacity(0.2),
              'Break',
              'Personal time/break',
              Icons.pause_circle,
              Colors.orange,
            ),
            const SizedBox(height: 12),
            _buildLegendItem(
              Colors.grey.withOpacity(0.2),
              'Past Date',
              'Cannot be modified',
              Icons.history,
              Colors.grey,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info, color: Colors.blue, size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Numbers on dates show the count of scheduled time slots.',
                      style: TextStyle(fontSize: 12, color: Colors.blue),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color backgroundColor, String title, String description, IconData icon, Color iconColor) {
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: backgroundColor,
            border: Border.all(color: iconColor.withOpacity(0.3)),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Icon(icon, size: 14, color: iconColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                description,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _getDayName(int weekday) {
    switch (weekday) {
      case 1: return 'Monday';
      case 2: return 'Tuesday';
      case 3: return 'Wednesday';
      case 4: return 'Thursday';
      case 5: return 'Friday';
      case 6: return 'Saturday';
      case 7: return 'Sunday';
      default: return '';
    }
  }

  void _showDateRangeDialog() {
    if (!_canEdit) return;

    DateTime? startDate = DateTime.now();
    DateTime? endDate = DateTime.now().add(const Duration(days: 1));
    TimeSlotStatus selectedStatus = TimeSlotStatus.available;
    final locationController = TextEditingController();
    final descriptionController = TextEditingController();
    final clientController = TextEditingController();

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Set Date Range Availability'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Date Range Selection
                    const Text(
                      'Date Range',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Column(
                      children: [
                        InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: startDate ?? DateTime.now(),
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(const Duration(days: 365)),
                            );
                            if (picked != null) {
                              setState(() {
                                startDate = picked;
                                if (endDate != null && endDate!.isBefore(picked)) {
                                  endDate = picked;
                                }
                              });
                            }
                          },
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.calendar_today, size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  startDate != null
                                      ? '${startDate!.day}/${startDate!.month}/${startDate!.year}'
                                      : 'Start Date',
                                  style: TextStyle(
                                    color: startDate != null ? Colors.black : Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Icon(Icons.arrow_downward, color: Colors.grey),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: endDate ?? DateTime.now().add(const Duration(days: 1)),
                              firstDate: startDate ?? DateTime.now(),
                              lastDate: DateTime.now().add(const Duration(days: 365)),
                            );
                            if (picked != null) {
                              setState(() {
                                endDate = picked;
                              });
                            }
                          },
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.calendar_today, size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  endDate != null
                                      ? '${endDate!.day}/${endDate!.month}/${endDate!.year}'
                                      : 'End Date',
                                  style: TextStyle(
                                    color: endDate != null ? Colors.black : Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Status Selection
                    const Text(
                      'Status',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: TimeSlotStatus.values.map((status) {
                          String label;
                          IconData icon;
                          Color color;
                          String description;

                          switch (status) {
                            case TimeSlotStatus.available:
                              label = 'Available';
                              icon = Icons.check_circle;
                              color = Colors.green;
                              description = 'Open for bookings';
                              break;
                            case TimeSlotStatus.occupied:
                              label = 'Occupied';
                              icon = Icons.cancel;
                              color = Colors.red;
                              description = 'Busy with event/appointment';
                              break;
                            case TimeSlotStatus.free:
                              label = 'Break';
                              icon = Icons.pause_circle;
                              color = Colors.orange;
                              description = 'Personal time/break';
                              break;
                          }

                          return RadioListTile<TimeSlotStatus>(
                            value: status,
                            groupValue: selectedStatus,
                            onChanged: (value) {
                              setState(() {
                                selectedStatus = value!;
                              });
                            },
                            title: Row(
                              children: [
                                Icon(icon, color: color, size: 20),
                                const SizedBox(width: 8),
                                Text(label),
                              ],
                            ),
                            subtitle: Text(
                              description,
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 12,
                              ),
                            ),
                            activeColor: color,
                          );
                        }).toList(),
                      ),
                    ),

                    // Event Details (for occupied status)
                    if (selectedStatus == TimeSlotStatus.occupied) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Event Details',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: locationController,
                        decoration: InputDecoration(
                          labelText: 'Event Location *',
                          hintText: 'e.g., Concert Hall, Verona',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          prefixIcon: const Icon(Icons.location_on),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: clientController,
                        decoration: InputDecoration(
                          labelText: 'Client/Organizer Name',
                          hintText: 'Name of the client or event organizer',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          prefixIcon: const Icon(Icons.person),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: descriptionController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: 'Event Description',
                          hintText: 'Brief description of the event',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          prefixIcon: const Icon(Icons.description),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                SizedBox(
                  width: 140,
                  child: ElevatedButton(
                    onPressed: () {
                      if (startDate == null || endDate == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please select both start and end dates'),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }

                      if (startDate!.isAfter(endDate!)) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Start date must be before end date'),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }

                      if (selectedStatus == TimeSlotStatus.occupied && locationController.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please enter event location'),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }

                      // Create availability for the date range
                      _createDateRangeAvailability(
                        startDate: startDate!,
                        endDate: endDate!,
                        status: selectedStatus,
                        location: locationController.text.trim(),
                        description: descriptionController.text.trim(),
                        clientName: clientController.text.trim(),
                      );

                      Navigator.of(context).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Set Availability',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _createDateRangeAvailability({
    required DateTime startDate,
    required DateTime endDate,
    required TimeSlotStatus status,
    required String location,
    required String description,
    required String clientName,
  }) async {
    try {
      final calendarProvider = context.read<CalendarProvider>();
      DateTime currentDate = startDate;
      final endDateOnly = DateTime(endDate.year, endDate.month, endDate.day);

      // Create availability for each day in the range
      while (currentDate.isBefore(endDateOnly.add(const Duration(days: 1)))) {
        final timeSlot = TimeSlot(
          id: '${currentDate.millisecondsSinceEpoch}_range',
          startTime: DateTime(currentDate.year, currentDate.month, currentDate.day, 9, 0),
          endTime: DateTime(currentDate.year, currentDate.month, currentDate.day, 18, 0),
          status: status,
          eventLocation: location.isNotEmpty ? location : null,
          eventDescription: description.isNotEmpty ? description : null,
          clientName: clientName.isNotEmpty ? clientName : null,
        );

        await calendarProvider.addTimeSlot(
          artistId: _effectiveUserId!,
          date: currentDate,
          timeSlot: timeSlot,
        );

        // Move to next day
        currentDate = currentDate.add(const Duration(days: 1));
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Availability set for ${startDate.day}/${startDate.month} to ${endDate.day}/${endDate.month}'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
