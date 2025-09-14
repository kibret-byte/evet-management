import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_event/providers/enhanced_event_provider.dart';
import 'package:final_event/models/event.dart';
import 'package:final_event/config/app_routes.dart';
import 'package:final_event/services/enhanced_admin_service.dart';
import 'package:final_event/widgets/admin/enhanced_admin_event_card.dart';
import 'package:final_event/widgets/common/themed_dialog.dart';
import 'package:final_event/widgets/common/app_drawer.dart';
import 'package:final_event/constants/app_constants.dart';

class EnhancedEventManagementScreen extends StatefulWidget {
  const EnhancedEventManagementScreen({super.key});

  @override
  State<EnhancedEventManagementScreen> createState() => _EnhancedEventManagementScreenState();
}

class _EnhancedEventManagementScreenState extends State<EnhancedEventManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final EnhancedAdminService _adminService = EnhancedAdminService();
  final TextEditingController _searchController = TextEditingController();

  String? _selectedCategory;
  EventStatus? _selectedStatus;
  final List<String> _selectedEvents = [];
  bool _isSelectionMode = false;
  bool _isLoading = false;

  // Available categories matching your event system
  final List<String> _categories = AppConstants.eventCategories;

  @override
  void initState() {
    super.initState();
    // _tabController = TabController(length: 4, vsync: this); // Updated to include deactivated
    _tabController = TabController(length: 4, vsync: this, initialIndex: 1);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadEvents();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadEvents() async {
    setState(() => _isLoading = true);
    try {
      final eventProvider = Provider.of<EnhancedEventProvider>(context, listen: false);
      await eventProvider.loadEvents();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading events: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: Text(
          'Event Management',
          style: theme.textTheme.headlineSmall?.copyWith(
            color: theme.colorScheme.onPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        elevation: 0,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48.0),
          child: Container(
            color: theme.colorScheme.primary,
            child: TabBar(
              controller: _tabController,
              labelColor: theme.colorScheme.onPrimary,
              unselectedLabelColor: theme.colorScheme.onPrimary.withOpacity(0.7),
              indicatorColor: theme.colorScheme.onPrimary,
              tabs: const [
                Tab(text: 'All Events'),
                Tab(text: 'upcoming'),
                Tab(text: 'Cancelled'),
                Tab(text: 'Deactivated'),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Search and Filter Section
          Container(
            color: theme.colorScheme.surface,
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    labelText: 'Search events...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: theme.colorScheme.primary),
                    ),
                  ),
                  onChanged: (value) => setState(() {}),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedCategory,
                        decoration: InputDecoration(
                          labelText: 'Filter by Category',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: theme.colorScheme.primary),
                          ),
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: null, 
                            child: Text(
                              'All Categories',
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                          ..._categories.map((category) => DropdownMenuItem(
                            value: category,
                            child: Text(
                              category,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                              style: const TextStyle(fontSize: 14),
                            ),
                          )),
                        ],
                        onChanged: (value) => setState(() => _selectedCategory = value),
                        isExpanded: true,
                        menuMaxHeight: 300,
                        dropdownColor: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 16),
                  ],
                ),
              ],
            ),
          ),

          // Events List
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildEventsList(null),
                _buildEventsList(EventStatus.upcoming),
                _buildEventsList(EventStatus.cancelled),
                _buildEventsList(EventStatus.deactivated),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEventsList(EventStatus? statusFilter) {
    return Consumer<EnhancedEventProvider>(
      builder: (context, eventProvider, child) {
        if (_isLoading || eventProvider.isLoading) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(color: Theme.of(context).colorScheme.primary),
                const SizedBox(height: 16),
                Text(
                  'Loading events...',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          );
        }

        List<Event> events = eventProvider.events;

        // Apply status filter
        if (statusFilter != null) {
          if (statusFilter == EventStatus.upcoming) {
            // For upcoming events, check both status and date logic
            final now = DateTime.now();
            events = events.where((event) {
              final isUpcoming = event.status == EventStatus.upcoming &&
                  (event.startDate.isAfter(now) || 
                   (event.startDate.isBefore(now) && event.endDate.isAfter(now)));
              
              debugPrint('Admin Event "${event.title}": status=${event.status}, startDate=${event.startDate}, endDate=${event.endDate}, now=$now, isUpcoming=$isUpcoming');
              
              return isUpcoming;
            }).toList();
          } else {
            events = events.where((event) => event.status == statusFilter).toList();
          }
        } else if (_selectedStatus != null) {
          if (_selectedStatus == EventStatus.upcoming) {
            // For upcoming events, check both status and date logic
            final now = DateTime.now();
            events = events.where((event) {
              final isUpcoming = event.status == EventStatus.upcoming &&
                  (event.startDate.isAfter(now) || 
                   (event.startDate.isBefore(now) && event.endDate.isAfter(now)));
              
              debugPrint('Admin Event "${event.title}": status=${event.status}, startDate=${event.startDate}, endDate=${event.endDate}, now=$now, isUpcoming=$isUpcoming');
              
              return isUpcoming;
            }).toList();
          } else {
            events = events.where((event) => event.status == _selectedStatus).toList();
          }
        }

        // Apply category filter
        if (_selectedCategory != null) {
          events = events.where((event) => event.category == _selectedCategory).toList();
        }

        // Apply search filter
        if (_searchController.text.isNotEmpty) {
          final query = _searchController.text.toLowerCase();
          events = events.where((event) {
            final title = event.title.toLowerCase();
            final description = event.description.toLowerCase();
            final organizer = event.organizerName.toLowerCase();
            return title.contains(query) ||
                description.contains(query) ||
                organizer.contains(query);
          }).toList();
        }

        if (events.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.event_busy,
                  size: 64,
                  color: Theme.of(context).disabledColor,
                ),
                const SizedBox(height: 16),
                Text(
                  'No events found',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Theme.of(context).disabledColor,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Try adjusting your filters or create a new event',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).disabledColor,
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: _loadEvents,
          color: Theme.of(context).colorScheme.primary,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: events.length,
            itemBuilder: (context, index) {
              final event = events[index];
              final isSelected = _selectedEvents.contains(event.id);

              return _isSelectionMode
                  ? Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: CheckboxListTile(
                  value: isSelected,
                  onChanged: (value) {
                    setState(() {
                      if (value == true) {
                        _selectedEvents.add(event.id);
                      } else {
                        _selectedEvents.remove(event.id);
                      }
                    });
                  },
                  title: EnhancedAdminEventCard(
                    event: event,
                    onView: () => _viewEventDetails(event),
                    onEdit: () => _editEvent(event),
                    onDelete: () => _deleteEvent(event),
                    onToggleStatus: () => _toggleEventStatus(event),
                    showActions: false, // Hide actions in selection mode
                  ),
                ),
              )
                  : Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: EnhancedAdminEventCard(
                  event: event,
                  onView: () => _viewEventDetails(event),
                  onEdit: () => _editEvent(event),
                  onDelete: () => _deleteEvent(event),
                  onToggleStatus: () => _toggleEventStatus(event),
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _viewEventDetails(Event event) {
    Navigator.pushNamed(
      context,
      AppRoutes.eventDetails,
      arguments: event,
    );
  }

  void _editEvent(Event event) {
    Navigator.pushNamed(
      context,
      AppRoutes.editEventArtist,
      arguments: event,
    ).then((result) {
      if (result == true) {
        _loadEvents();
      }
    });
  }

  Future<void> _deleteEvent(Event event) async {
    final confirmed = await ThemedConfirmDialog.show(
      context: context,
      title: 'Delete Event',
      message: 'Are you sure you want to delete "${event.title}"? This action cannot be undone.',
      confirmText: 'Delete',
      confirmColor: Colors.red,
    );

    if (confirmed == true) {
      try {
        final eventProvider = Provider.of<EnhancedEventProvider>(context, listen: false);
        await eventProvider.deleteEvent(event.id);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Event deleted successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }

        // Log the activity
        await _adminService.logActivity(
          action: 'event_deleted',
          userId: event.id,
          metadata: {'eventTitle': event.title},
        );
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error deleting event: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _toggleEventStatus(Event event) async {
    EventStatus newStatus;
    String actionText;

    switch (event.status) {
      case EventStatus.upcoming:
        newStatus = EventStatus.deactivated;
        actionText = 'deactivated';
        break;

      case EventStatus.deactivated:
        newStatus = EventStatus.upcoming;
        actionText = 'reactivated';
        break;
      default:
        newStatus = EventStatus.upcoming;
        actionText = 'upcoming';
    }

    try {
      final eventProvider = Provider.of<EnhancedEventProvider>(context, listen: false);
      await eventProvider.updateEventStatus(event.id, newStatus);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Event $actionText successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }

      // Log the activity
      await _adminService.logActivity(
        action: 'event_status_changed',
        userId: event.id,
        metadata: {
          'eventTitle': event.title,
          'newStatus': newStatus.toString(),
          'oldStatus': event.status.toString(),
        },
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating event status: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }


}
