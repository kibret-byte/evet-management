import 'package:flutter/foundation.dart';
import 'package:final_event/models/event.dart';
import 'package:final_event/services/event_service.dart';
import 'package:final_event/services/content_moderation_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/app_disposal_manager.dart';
import 'dart:async';

const String _debugTag = '[EnhancedEventProvider]';

enum FilterType {
  all,
  upcoming,
  nearby,
  recommended,
  category,
  skill,
  location,
  multiple,
  myEvents,
  deactivated,
}

enum MyEventFilter {
  all,
  upcoming,
  completed,
  cancelled
}

class EnhancedEventProvider with ChangeNotifier, ProviderDisposableMixin {
  final EventService _eventService = EventService();
  final ContentModerationService _contentModerationService = ContentModerationService();

  List<Event> _events = [];
  List<Event> _filteredEvents = [];
  bool _isLoading = false; // Single loading state
  FilterType _currentFilter = FilterType.all;
  MyEventFilter _currentMyEventFilter = MyEventFilter.upcoming;
  
  // Pagination support
  static const int _defaultPageSize = 20;
  int _currentPage = 0;
  bool _hasMoreEvents = true;

  String _selectedCategory = '';
  String _selectedSkill = '';
  String _locationFilter = '';
  double _nearbyRadius = 10.0;
  List<String> _selectedSkills = [];
  List<String> _selectedCategories = [];
  bool _useLocationFilter = false;
  String? _currentUserId;
  StreamSubscription? _eventsSubscription;

  // Getters
  List<Event> get events => _events;
  List<Event> get filteredEvents => _filteredEvents;
  bool get isLoading => _isLoading;
  FilterType get currentFilter => _currentFilter;
  MyEventFilter get currentMyEventFilter => _currentMyEventFilter;
  String get selectedCategory => _selectedCategory;
  String get selectedSkill => _selectedSkill;
  String get locationFilter => _locationFilter;
  double get nearbyRadius => _nearbyRadius;
  List<String> get selectedSkills => _selectedSkills;
  List<String> get selectedCategories => _selectedCategories;
  
  // Pagination getters
  int get currentPage => _currentPage;
  bool get hasMoreEvents => _hasMoreEvents;

  // Set loading state with proper notification
  void _setLoading(bool loading) {
    debugPrint('$_debugTag Setting loading state: $loading (was: $_isLoading)');
    if (_isLoading != loading) {
      _isLoading = loading;
      debugPrint('$_debugTag Notifying listeners of loading state change');
      notifyListeners();
    }
  }

  // Set current user ID for blocking functionality
  void setCurrentUserId(String userId) {
    _currentUserId = userId;
  }

  // Filter out events from blocked users
  Future<List<Event>> _filterBlockedUsers(List<Event> events) async {
    if (_currentUserId == null) return events;
    
    try {
      final blockedUsers = await _contentModerationService.getBlockedUsers(_currentUserId!).first;
      final blockedUserIds = blockedUsers.map((block) => block.blockedUserId).toSet();
      
      return events.where((event) => !blockedUserIds.contains(event.organizerId)).toList();
    } catch (e) {
      debugPrint('$_debugTag Error filtering blocked users: $e');
      return events;
    }
  }

  Future<void> loadEvents() async {
    _setLoading(true);
    debugPrint('$_debugTag Loading events...');

    try {
      // Cancel any existing subscription
      _eventsSubscription?.cancel();
      
      final eventsStream = _eventService.getAllEvents();
      _eventsSubscription = eventsStream.listen((events) async {
        debugPrint('$_debugTag Events loaded: ${events.length}');
        events.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        _events = events;
        
        // Apply the current filter after loading events
        if (_currentFilter == FilterType.myEvents && _currentUserId != null) {
          debugPrint('$_debugTag Applying my event filter for current user: $_currentUserId');
          await _applyMyEventFilter(_currentUserId!);
        } else {
          debugPrint('$_debugTag Applying current filter: $_currentFilter');
          await _applyCurrentFilter();
        }
        
        // Set loading to false after events are loaded and filtered
        _setLoading(false);
      });
      
      // Register subscription for automatic disposal
      registerSubscription(_eventsSubscription!);
    } catch (e) {
      debugPrint('$_debugTag Error loading events: $e');
      _setLoading(false);
    }
  }

  // Simplified: Load events for specific tab - single loading state
  Future<void> loadEventsForTab(FilterType filterType, {String? userId, MyEventFilter? myEventFilter}) async {
    _setLoading(true); // Start loading
    
    // Reset pagination for new tab
    resetPagination();

    try {
      debugPrint('$_debugTag Loading events for tab: $filterType, userId: $userId, myEventFilter: $myEventFilter');

      // Load fresh events
      final eventsStream = _eventService.getAllEvents();
      await for (final events in eventsStream) {
        debugPrint('$_debugTag Tab events loaded: ${events.length}');
        events.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        _events = events;

        // Apply the specific filter
        _currentFilter = filterType;
        if (myEventFilter != null) {
          _currentMyEventFilter = myEventFilter;
        }

        if (filterType == FilterType.myEvents && userId != null) {
          debugPrint('$_debugTag Applying my event filter for user: $userId');
          await _applyMyEventFilter(userId);
        } else {
          debugPrint('$_debugTag Applying current filter: $filterType');
          await _applyCurrentFilter();
        }
        
        debugPrint('$_debugTag Final filtered events count: ${_filteredEvents.length}');
        break;
      }
    } catch (e) {
      debugPrint('$_debugTag Error loading events for tab: $e');
      rethrow;
    } finally {
      _setLoading(false); // Always stop loading
    }
  }

  Future<void> clearAllFilters() async {
    debugPrint('$_debugTag Clearing all filters...');
    _currentFilter = FilterType.all;
    _selectedCategory = '';
    _selectedSkill = '';
    _locationFilter = '';
    _nearbyRadius = 10.0;
    _selectedSkills.clear();
    _selectedCategories.clear();
    _useLocationFilter = false;
    await _applyCurrentFilter();
  }

  Future<void> filterMyEvents(String userId, MyEventFilter filter) async {
    debugPrint('$_debugTag Filtering my events for user: $userId with filter: $filter');
    _currentFilter = FilterType.myEvents;
    _currentMyEventFilter = filter;
    await _applyMyEventFilter(userId);
  }

  Future<void> _applyMyEventFilter(String userId) async {
    final myEvents = _events.where((event) => event.organizerId == userId).toList();
    debugPrint('$_debugTag Found ${myEvents.length} events for user $userId');

    // Debug: Print all events and their statuses
    for (final event in myEvents) {
      debugPrint('$_debugTag Event: ${event.title}, Status: ${event.status}, OrganizerID: ${event.organizerId}');
    }

    switch (_currentMyEventFilter) {
      case MyEventFilter.all:
        _filteredEvents = myEvents;
        break;
      case MyEventFilter.upcoming:
        _filteredEvents = myEvents.where((event) {
          final now = DateTime.now();
          final isUpcoming = event.status == EventStatus.upcoming &&
              (event.startDate.isAfter(now) || 
               (event.startDate.isBefore(now) && event.endDate.isAfter(now)));
          
          debugPrint('$_debugTag MyEvent "${event.title}": status=${event.status}, startDate=${event.startDate}, endDate=${event.endDate}, now=$now, isUpcoming=$isUpcoming');
          
          return isUpcoming;
        }).toList();
        break;
      case MyEventFilter.completed:
        _filteredEvents = myEvents.where((event) =>
        event.status == EventStatus.completed).toList();
        break;
      case MyEventFilter.cancelled:
        _filteredEvents = myEvents.where((event) =>
        event.status == EventStatus.cancelled).toList();
        break;
    }

    _filteredEvents.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    debugPrint('$_debugTag Filtered events count: ${_filteredEvents.length}');

    // Debug: Print filtered events
    for (final event in _filteredEvents) {
      debugPrint('$_debugTag Filtered Event: ${event.title}, Status: ${event.status}');
    }
    
    // Important: Notify listeners after updating filtered events
    notifyListeners();
  }

  Future<void> createEvent({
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
    debugPrint('$_debugTag Creating event: $title');
    try {
      await _eventService.createEvent(
        title: title,
        description: description,
        organizerId: organizerId,
        organizerName: organizerName,
        startDate: startDate,
        endDate: endDate,
        location: location,
        skills: skills,
        category: category,
        imageUrl: imageUrl,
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
      // Auto-reload events after creation
      await loadEvents();
    } catch (e) {
      debugPrint('$_debugTag Error creating event: $e');
      rethrow;
    }
  }

  Future<void> deleteEvent(String eventId) async {
    debugPrint('$_debugTag Deleting event: $eventId');
    try {
      await _eventService.deleteEvent(eventId);
      await loadEvents();
    } catch (e) {
      debugPrint('$_debugTag Error deleting event: $e');
      rethrow;
    }
  }

  Future<void> cancelEvent(String eventId) async {
    debugPrint('$_debugTag Cancelling event: $eventId');
    try {
      await _eventService.updateEvent(eventId, {
        'status': 'cancelled',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await loadEvents();
    } catch (e) {
      debugPrint('$_debugTag Error cancelling event: $e');
      rethrow;
    }
  }

  Future<void> filterEvents(FilterType filterType, {String? category, String? skill}) async {
    debugPrint('$_debugTag Filtering events with filter: $filterType');
    _currentFilter = filterType;
    if (filterType == FilterType.category && category != null) {
      _selectedCategory = category;
    } else if (filterType == FilterType.skill && skill != null) {
      _selectedSkill = skill;
    }

    await _applyCurrentFilter();
  }

  void setLocationFilter(String location) {
    debugPrint('$_debugTag Setting location filter to: $location');
    _locationFilter = location;
    _useLocationFilter = location.isNotEmpty;
    notifyListeners();
  }

  void toggleSkillSelection(String skill) {
    debugPrint('$_debugTag Toggling skill: $skill');
    if (_selectedSkills.contains(skill)) {
      _selectedSkills.remove(skill);
    } else {
      _selectedSkills.add(skill);
    }
    notifyListeners();
  }

  void toggleCategorySelection(String category) {
    debugPrint('$_debugTag Toggling category: $category');
    if (_selectedCategories.contains(category)) {
      _selectedCategories.remove(category);
    } else {
      _selectedCategories.add(category);
    }
    notifyListeners();
  }

  Future<void> applyMultipleFilters() async {
    debugPrint('$_debugTag Applying multiple filters...');
    _currentFilter = FilterType.multiple;
    await _applyCurrentFilter();
  }

  Future<void> setNearbyRadius(double radius) async {
    debugPrint('$_debugTag Setting nearby radius to: $radius');
    _nearbyRadius = radius;
    if (_currentFilter == FilterType.nearby) {
      await _applyCurrentFilter();
    }
  }

  Future<void> loadRecommendedEvents(List<String> skills) async {
    _setLoading(true);
    debugPrint('$_debugTag Loading recommended events for skills: $skills');

    try {
      final eventsStream = _eventService.getRecommendedEvents(skills);
      await for (final events in eventsStream) {
        debugPrint('$_debugTag Recommended events received: ${events.length}');
        events.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        _events = events;
        _filteredEvents = events;
        _currentFilter = FilterType.recommended;
        break;
      }
    } catch (e) {
      debugPrint('$_debugTag Error loading recommended events: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Load more events for pagination
  Future<void> loadMoreEvents(int page, int pageSize) async {
    if (_isLoading) return;
    
    debugPrint('$_debugTag Loading more events: page $page, size $pageSize');
    _setLoading(true);
    
    try {
      // For now, we'll use a simpler approach by loading all events
      // and then slicing them for pagination display
      // This is more efficient for smaller datasets (< 1000 events)
      if (_events.length < 1000) {
        // Load all events if we don't have many
        final eventsStream = _eventService.getAllEvents();
        await for (final allEvents in eventsStream) {
          _events = allEvents;
          await _applyCurrentFilter();
          
          // Update pagination state
          _currentPage = page;
          _hasMoreEvents = _filteredEvents.length > (page + 1) * pageSize;
          
          debugPrint('$_debugTag Loaded ${allEvents.length} events. Filtered: ${_filteredEvents.length}');
          break;
        }
      } else {
        // For large datasets, we'll implement proper cursor-based pagination later
        debugPrint('$_debugTag Large dataset detected. Using simplified pagination for now.');
        _hasMoreEvents = false;
      }
    } catch (e) {
      debugPrint('$_debugTag Error loading more events: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Reset pagination state
  void resetPagination() {
    _currentPage = 0;
    _hasMoreEvents = true;
    debugPrint('$_debugTag Pagination reset');
  }

  Future<void> _applyCurrentFilter() async {
    debugPrint('$_debugTag Applying filter: $_currentFilter');

    List<Event> filteredEvents;

    switch (_currentFilter) {
      case FilterType.all:
        filteredEvents = _events.where((event) =>
        event.status == EventStatus.upcoming ||
            event.status == EventStatus.cancelled ||
            event.status == EventStatus.completed ||
            event.status == EventStatus.deactivated).toList();
        debugPrint('$_debugTag All events count: ${filteredEvents.length}');
        break;

      case FilterType.upcoming:
        filteredEvents = _events.where((event) {
          final now = DateTime.now();
          final isUpcoming = event.status == EventStatus.upcoming &&
              (event.startDate.isAfter(now) || 
               (event.startDate.isBefore(now) && event.endDate.isAfter(now)));
          
          debugPrint('$_debugTag Event "${event.title}": status=${event.status}, startDate=${event.startDate}, endDate=${event.endDate}, now=$now, isUpcoming=$isUpcoming');
          
          return isUpcoming;
        }).toList();
        debugPrint('$_debugTag Upcoming events count: ${filteredEvents.length}');
        break;

      case FilterType.deactivated:
        filteredEvents = _events.where((event) =>
        event.status == EventStatus.deactivated).toList();
        break;

      case FilterType.category:
        filteredEvents = _events.where((event) =>
        event.category.toLowerCase() == _selectedCategory.toLowerCase() &&
            (event.status == EventStatus.upcoming ||
                event.status == EventStatus.cancelled ||
                event.status == EventStatus.completed ||
                event.status == EventStatus.deactivated)).toList();
        break;

      case FilterType.skill:
        filteredEvents = _events.where((event) =>
        event.skills.any((skill) =>
            skill.toLowerCase().contains(_selectedSkill.toLowerCase())) &&
            (event.status == EventStatus.upcoming ||
                event.status == EventStatus.cancelled ||
                event.status == EventStatus.completed ||
                event.status == EventStatus.deactivated)).toList();
        break;

      case FilterType.location:
      case FilterType.nearby:
        filteredEvents = _locationFilter.isNotEmpty
            ? _events.where((event) =>
        event.location.toLowerCase().contains(_locationFilter.toLowerCase()) &&
            (event.status == EventStatus.upcoming ||
                event.status == EventStatus.cancelled ||
                event.status == EventStatus.completed ||
                event.status == EventStatus.deactivated)).toList()
            : _events.where((event) =>
        event.status == EventStatus.upcoming ||
            event.status == EventStatus.cancelled ||
            event.status == EventStatus.completed ||
            event.status == EventStatus.deactivated).toList();
        break;

      case FilterType.multiple:
        filteredEvents = _events.where((event) =>
        event.status == EventStatus.upcoming ||
            event.status == EventStatus.cancelled ||
            event.status == EventStatus.completed ||
            event.status == EventStatus.deactivated).toList();

        if (_selectedCategories.isNotEmpty) {
          filteredEvents = filteredEvents.where(
                  (event) => _selectedCategories.contains(event.category)).toList();
        }
        if (_selectedSkills.isNotEmpty) {
          filteredEvents = filteredEvents.where(
                  (event) => event.skills.any((skill) => _selectedSkills.contains(skill))).toList();
        }
        if (_useLocationFilter && _locationFilter.isNotEmpty) {
          filteredEvents = filteredEvents.where((event) =>
              event.location.toLowerCase().contains(_locationFilter.toLowerCase())).toList();
        }
        break;

      case FilterType.recommended:
        filteredEvents = [];
        break;

      case FilterType.myEvents:
        // For myEvents, we need to filter by the current user ID
        // This will be handled by the calling method that sets the userId
        filteredEvents = _events.where((event) =>
        event.status == EventStatus.upcoming ||
            event.status == EventStatus.cancelled ||
            event.status == EventStatus.completed ||
            event.status == EventStatus.deactivated).toList();
        break;
    }

    // Filter out events from blocked users
    _filteredEvents = await _filterBlockedUsers(filteredEvents);
    
    _filteredEvents.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    debugPrint('$_debugTag Filtered events count: ${_filteredEvents.length}');
    notifyListeners();
  }

  Future<void> updateEvent({
    required String eventId,
    required String title,
    required String description,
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
    debugPrint('$_debugTag Updating event: $eventId');
    try {
      final data = {
        'title': title,
        'description': description,
        'startDate': Timestamp.fromDate(startDate),
        'endDate': Timestamp.fromDate(endDate),
        'location': location,
        'skills': skills,
        'category': category,
        'imageUrl': imageUrl,
        'programs': programs,
        'maxAttendees': maxAttendees,
        'ticketPrice': ticketPrice,
        'contactInfo': contactInfo,
        'organizerWebsite': organizerWebsite,
        'minAge': minAge,
        'maxAge': maxAge,
        'registrationDeadline': registrationDeadline != null
            ? Timestamp.fromDate(registrationDeadline)
            : null,
        'isFree': isFree,
        'eventType': eventType,
        'tags': tags,
      };

      await _eventService.updateEvent(eventId, data);
      await loadEvents();
    } catch (e) {
      debugPrint('$_debugTag Error updating event: $e');
      rethrow;
    }
  }

  void clearFilteredEvents() {
    debugPrint('$_debugTag Clearing filtered events...');
    _filteredEvents = [];
    notifyListeners();
  }

  Future<void> updateEventStatus(String eventId, EventStatus newStatus) async {
    debugPrint('$_debugTag Updating status for event: $eventId to $newStatus');

    // Ensure only the 4 allowed statuses are used
    if (newStatus != EventStatus.upcoming &&
        newStatus != EventStatus.cancelled &&
        newStatus != EventStatus.completed &&
        newStatus != EventStatus.deactivated) {
      throw Exception('Invalid event status. Only upcoming, cancelled, completed, and deactivated are allowed.');
    }

    try {
      await _eventService.updateEvent(eventId, {
        'status': newStatus.toString().split('.').last,
      });

      final eventIndex = _events.indexWhere((event) => event.id == eventId);
      if (eventIndex != -1) {
        _events[eventIndex] = _events[eventIndex].copyWith(status: newStatus);
      }

      final filteredIndex = _filteredEvents.indexWhere((event) => event.id == eventId);
      if (filteredIndex != -1) {
        _filteredEvents[filteredIndex] = _filteredEvents[filteredIndex].copyWith(status: newStatus);
      }

      notifyListeners();
    } catch (e) {
      debugPrint('$_debugTag Error updating event status: $e');
      rethrow;
    }
  }

  /// Dispose of all resources when the provider is no longer needed
  @override
  void dispose() {
    debugPrint('🔄 Disposing EnhancedEventProvider resources');
    
    // Clear data
    _events.clear();
    _filteredEvents.clear();
    _isLoading = false;
    
    // Reset pagination
    resetPagination();
    
    // Cancel any active subscriptions
    _eventsSubscription?.cancel();
    _currentFilter = FilterType.all;
    _currentMyEventFilter = MyEventFilter.upcoming;
    _selectedCategory = '';
    _selectedSkill = '';
    _locationFilter = '';
    _nearbyRadius = 10.0;
    _selectedSkills.clear();
    _selectedCategories.clear();
    _useLocationFilter = false;
    _currentUserId = null;
    _eventsSubscription?.cancel();
    
    // Dispose of all registered resources
    disposeAppResources();
    
    debugPrint('✅ EnhancedEventProvider resources disposed successfully');
    super.dispose();
  }

  // Memory optimization: Clear old events to prevent memory buildup
  void clearOldEvents() {
    if (_events.length > 1000) {
      debugPrint('$_debugTag Clearing old events to prevent memory buildup');
      final recentEvents = _events.take(500).toList(); // Keep only 500 most recent
      _events = recentEvents;
      _applyCurrentFilter(); // Re-apply filter
    }
  }

  // Memory optimization: Clear cache periodically
  void clearCache() {
    debugPrint('$_debugTag Clearing event cache');
    _events.clear();
    _filteredEvents.clear();
    resetPagination();
  }
}