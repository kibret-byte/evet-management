import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
// import '../../screens/bookings/provider/auth_provider.dart';
import 'package:final_event/providers/enhanced_event_provider.dart';
import 'package:final_event/config/app_routes.dart';
import 'package:final_event/widgets/event/enhanced_event_card.dart';
import 'package:final_event/services/user_service.dart';
import 'package:final_event/models/event.dart';
import '../../../models/user_role.dart';
import '../../../providers/enhanced_event_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../utils/performance_monitor.dart';
import '../../../utils/memory_optimizer.dart';
import '../../../constants/app_constants.dart';
import '../../../utils/safe_context.dart';
import '../../../widgets/enhanced_event_list_item.dart';
import '../../../screens/events/artist/create_event_screen.dart';
import '../../../screens/events/artist/event_details_screen.dart';

class EnhancedEventsScreen extends StatefulWidget {
  const EnhancedEventsScreen({super.key});

  @override
  State<EnhancedEventsScreen> createState() => _EnhancedEventsScreenState();
}

class _EnhancedEventsScreenState extends State<EnhancedEventsScreen>
    with TickerProviderStateMixin, MemoryOptimizedWidget {
  final UserService _userService = UserService();
  late TabController _tabController;

  // Performance optimization: Cache screen dimensions to avoid MediaQuery calls in build
  late double _screenWidth;
  late double _screenHeight;
  late bool _isSmallScreen;
  late bool _isMediumScreen;
  late bool _isLargeScreen;
  
  // Performance optimization: Cache responsive values
  late double _horizontalPadding;
  late double _verticalSpacing;
  late double _headerHeight;
  late double _tabBarHeight;
  late double _filterChipHeight;
  late double _borderRadius;
  late double _elevation;
  
  // Performance optimization: Cache typography values
  late double _titleFontSize;
  late double _subtitleFontSize;
  late double _tabFontSize;
  late double _chipFontSize;
  late double _bodyFontSize;
  late double _captionFontSize;

  final List<String> _categories = AppConstants.eventCategories;
  final List<String> _skills = [
    'Singing', 'Dancing', 'Photography', 'Design', 'Programming', 'Marketing',
  ];

  // Performance optimization: Cache for event data
  final Map<String, Event> _eventCache = {};
  bool _isInitialized = false;
  
  // Pagination and lazy loading for large event lists
  static const int _pageSize = 20; // Load 20 events at a time
  int _currentPage = 0;
  bool _hasMoreEvents = true;
  bool _isLoadingMore = false;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);

    // Add listener to handle tab changes
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _handleTabChange(_tabController.index);
      }
    });

    // Initialize scroll controller for pagination
    _scrollController.addListener(_onScroll);

    // Initialize with the first tab after the widget is built
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      debugPrint('🚀 Initializing first tab...');
      // Initialize responsive values
      _initializeResponsiveValues();
      // First load all events
      await _loadEvents();
      // Wait a bit for the stream to process
      await Future.delayed(Duration(milliseconds: 200));
      // Then handle the first tab
      await _handleTabChange(0);
      _isInitialized = true;
    });
  }

  // Performance optimization: Initialize responsive values once
  void _initializeResponsiveValues() {
    final mediaQuery = MediaQuery.of(context);
    _screenWidth = mediaQuery.size.width;
    _screenHeight = mediaQuery.size.height;
    
    _isSmallScreen = _screenWidth < 600;
    _isMediumScreen = _screenWidth >= 600 && _screenWidth < 900;
    _isLargeScreen = _screenWidth >= 900;
    
    _horizontalPadding = _isSmallScreen ? 20.0 : _isMediumScreen ? 32.0 : 40.0;
    _verticalSpacing = _isSmallScreen ? 12.0 : _isMediumScreen ? 16.0 : 20.0;
    _headerHeight = _isSmallScreen ? _screenHeight * 0.28 : _screenHeight * 0.22;
    _tabBarHeight = _isSmallScreen ? 52.0 : 60.0;
    _filterChipHeight = _isSmallScreen ? 44.0 : 60.0;
    _borderRadius = _isSmallScreen ? 12.0 : 16.0;
    _elevation = _isSmallScreen ? 2.0 : 4.0;
    
    _titleFontSize = _isSmallScreen ? 22.0 : _isMediumScreen ? 26.0 : 30.0;
    _subtitleFontSize = _isSmallScreen ? 16.0 : _isMediumScreen ? 18.0 : 20.0;
    _tabFontSize = _isSmallScreen ? 13.0 : _isMediumScreen ? 15.0 : 17.0;
    _chipFontSize = _isSmallScreen ? 13.0 : 15.0;
    _bodyFontSize = _isSmallScreen ? 14.0 : 16.0;
    _captionFontSize = _isSmallScreen ? 11.0 : 13.0;
  }

  @override
  void dispose() {
    // Dispose all controllers
    _tabController.dispose();
    _scrollController.dispose();
    
    // Cancel any pending operations
    _tabChangeDebounce?.cancel();
    
    // Clear event cache to prevent memory leaks
    _eventCache.clear();
    
    // Cancel any pending operations
    _cancelPendingOperations();
    
    super.dispose();
  }

  void _cancelPendingOperations() {
    // Cancel any pending operations if needed
    debugPrint('🧹 Disposing EnhancedEventsScreen resources');
  }

  // Performance optimization: Efficient scroll listener with throttling
  DateTime? _lastScrollTime;
  static const Duration _scrollThrottle = Duration(milliseconds: 100);
  
  void _onScroll() {
    // Throttle scroll events to prevent excessive calls
    final now = DateTime.now();
    if (_lastScrollTime != null && 
        now.difference(_lastScrollTime!) < _scrollThrottle) {
      return;
    }
    _lastScrollTime = now;
    
    // Only trigger pagination if we're near the end and have more events to load
    if (_hasMoreEvents && 
        !_isLoadingMore &&
        _scrollController.position.pixels >= 
        _scrollController.position.maxScrollExtent - 300) {
      _loadMoreEvents();
    }
  }

  // Load more events for pagination
  Future<void> _loadMoreEvents() async {
    if (_isLoadingMore || !_hasMoreEvents) return;
    
    _isLoadingMore = true;
    
    try {
      final eventProvider = Provider.of<EnhancedEventProvider>(context, listen: false);
      
      // Use the provider's pagination method
      await eventProvider.loadMoreEvents(_currentPage + 1, _pageSize);
      
      // Update local pagination state
      setState(() {
        _currentPage++;
        _hasMoreEvents = eventProvider.hasMoreEvents;
      });
      
      debugPrint('🔄 Loaded more events: page $_currentPage, hasMore: $_hasMoreEvents');
      
    } catch (e) {
      debugPrint('❌ Error loading more events: $e');
      // Don't revert page on error, just show the error
      if (mounted) {
        SafeContext.safeShowSnackBar(context, 'Error loading more events: $e');
      }
    } finally {
      _isLoadingMore = false;
    }
  }

  // Navigate to next page
  void _nextPage() {
    final eventProvider = Provider.of<EnhancedEventProvider>(context, listen: false);
    final totalEvents = eventProvider.filteredEvents?.length ?? 0;
    final totalPages = (totalEvents / _pageSize).ceil();
    
    if (_currentPage < totalPages - 1) {
      setState(() {
        _currentPage++;
        _hasMoreEvents = _currentPage < totalPages - 1;
      });
      debugPrint('🔄 Navigated to next page: $_currentPage');
    }
  }

  // Navigate to previous page
  void _previousPage() {
    if (_currentPage > 0) {
      final eventProvider = Provider.of<EnhancedEventProvider>(context, listen: false);
      final totalEvents = eventProvider.filteredEvents?.length ?? 0;
      final totalPages = (totalEvents / _pageSize).ceil();
      
      setState(() {
        _currentPage--;
        _hasMoreEvents = _currentPage < totalPages - 1;
      });
      debugPrint('🔄 Navigated to previous page: $_currentPage');
    }
  }

  // Jump to specific page
  void _jumpToPage(int page) {
    final eventProvider = Provider.of<EnhancedEventProvider>(context, listen: false);
    final totalEvents = eventProvider.filteredEvents?.length ?? 0;
    final totalPages = (totalEvents / _pageSize).ceil();
    
    if (page >= 0 && page < totalPages) {
      setState(() {
        _currentPage = page;
        _hasMoreEvents = page < totalPages - 1;
      });
      debugPrint('🔄 Jumped to page: $_currentPage');
    }
  }

  Future<void> _loadEvents() async {
    PerformanceMonitor().startOperation('load_events');
    final eventProvider = Provider.of<EnhancedEventProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
    
    debugPrint('🚀 _loadEvents called');
    debugPrint('🚀 Before loading - isLoading: ${eventProvider.isLoading}');
    debugPrint('🚀 Before loading - filteredEvents count: ${eventProvider.filteredEvents?.length ?? 'null'}');
    
    // Set current user ID for blocking functionality
    if (authProvider.user?.uid != null) {
      eventProvider.setCurrentUserId(authProvider.user!.uid);
    }
    
    await eventProvider.loadEvents();
    
    // Wait a bit for the stream to process
    await Future.delayed(Duration(milliseconds: 100));
    
    debugPrint('🚀 After loading - isLoading: ${eventProvider.isLoading}');
    debugPrint('🚀 After loading - filteredEvents count: ${eventProvider.filteredEvents?.length ?? 'null'}');
    
    PerformanceMonitor().endOperation('load_events');
  }

  // Performance optimization: Debounce tab changes to prevent rapid switching
  Timer? _tabChangeDebounce;
  static const Duration _tabChangeDelay = Duration(milliseconds: 300);
  
  Future<void> _handleTabChange(int index) async {
    // Cancel previous tab change if it's still pending
    _tabChangeDebounce?.cancel();
    
    // Debounce tab changes to prevent excessive API calls
    _tabChangeDebounce = Timer(_tabChangeDelay, () async {
      if (!mounted) return;
      
      PerformanceMonitor().startOperation('tab_change_$index');
      final eventProvider = Provider.of<EnhancedEventProvider>(context, listen: false);
      final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
      final userId = authProvider.user?.uid;

      // Reset pagination for new tab
      _resetPagination();

      // Set current user ID for blocking functionality
      if (userId != null) {
        eventProvider.setCurrentUserId(userId);
      }

      debugPrint('🔄 Tab changed to index: $index, userId: $userId');
      debugPrint('🔄 Before loading - isLoading: ${eventProvider.isLoading}');
      debugPrint('🔄 Before loading - filteredEvents count: ${eventProvider.filteredEvents?.length ?? 'null'}');

      try {
        switch (index) {
          case 0: // Upcoming Events
            debugPrint('🔄 Loading upcoming events...');
            await eventProvider.loadEventsForTab(FilterType.upcoming);
            break;
          case 1: // All Events
            await eventProvider.loadEventsForTab(FilterType.all);
            break;
          case 2: // My Events
            if (userId != null) {
              debugPrint('🔄 Loading My Events for user: $userId');
              await eventProvider.loadEventsForTab(FilterType.myEvents, userId: userId, myEventFilter: MyEventFilter.all);
            } else {
              debugPrint('🔄 No userId available for My Events tab');
            }
            break;
          case 3: // Completed
            if (userId != null) {
              debugPrint('🔄 Loading Completed Events for user: $userId');
              await eventProvider.loadEventsForTab(FilterType.myEvents, userId: userId, myEventFilter: MyEventFilter.completed);
            } else {
              debugPrint('🔄 No userId available for Completed Events tab');
            }
            break;
          case 4: // Cancelled
            if (userId != null) {
              debugPrint('🔄 Loading Cancelled Events for user: $userId');
              await eventProvider.loadEventsForTab(FilterType.myEvents, userId: userId, myEventFilter: MyEventFilter.cancelled);
            } else {
              debugPrint('🔄 No userId available for Cancelled Events tab');
            }
            break;
          case 5: // Deactivated Events
            await eventProvider.loadEventsForTab(FilterType.deactivated);
            break;
        }
        
        debugPrint('🔄 After loading - isLoading: ${eventProvider.isLoading}');
        debugPrint('🔄 After loading - filteredEvents count: ${eventProvider.filteredEvents?.length ?? 'null'}');
        
        // Memory optimization: Clear old events if we have too many
        if (eventProvider.events.length > 1000) {
          eventProvider.clearOldEvents();
        }
        
      } catch (e) {
        debugPrint('❌ Error handling tab change: $e');
      } finally {
        PerformanceMonitor().endOperation('tab_change_$index');
      }
    });
  }

  void _resetPagination() {
    _currentPage = 0;
    _isLoadingMore = false;
    
    // Update hasMoreEvents based on current events
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final eventProvider = Provider.of<EnhancedEventProvider>(context, listen: false);
        final totalEvents = eventProvider.filteredEvents?.length ?? 0;
        _hasMoreEvents = totalEvents > _pageSize;
        setState(() {});
      }
    });
    
    debugPrint('🔄 Pagination reset for new tab');
  }

  Widget _buildPaginationLoadingIndicator(ThemeData theme) {
    if (!_hasMoreEvents) return const SizedBox.shrink();
    
    final eventProvider = Provider.of<EnhancedEventProvider>(context, listen: false);
    final totalEvents = eventProvider.filteredEvents?.length ?? 0;
    final totalPages = (totalEvents / _pageSize).ceil();
    
    return Container(
      padding: EdgeInsets.all(_verticalSpacing),
      child: Center(
        child: Column(
          children: [
            if (_isLoadingMore) ...[
              CircularProgressIndicator(
                color: theme.colorScheme.primary,
                strokeWidth: 2,
              ),
              SizedBox(height: _verticalSpacing / 2),
              Text(
                'Loading more events...',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                  fontSize: _captionFontSize,
                ),
              ),
            ] else ...[
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: theme.colorScheme.primary.withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: Text(
                  'Scroll to load more',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontSize: _captionFontSize,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
            SizedBox(height: _verticalSpacing / 2),
            Text(
              'Page ${_currentPage + 1} of $totalPages',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.5),
                fontSize: _captionFontSize,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (totalEvents > 0) ...[
              SizedBox(height: 4),
              Text(
                '${totalEvents} total events',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.4),
                  fontSize: _captionFontSize - 1,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final eventProvider = Provider.of<EnhancedEventProvider>(context);
    final authProvider = Provider.of<AuthProviderAuth>(context);
    final userId = authProvider.user?.uid;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                _buildProfessionalHeader(theme),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(_borderRadius),
                        topRight: Radius.circular(_borderRadius),
                      ),
                    ),
                    child: Column(
                      children: [
                        _buildActiveFiltersSection(eventProvider, theme),
                        if (_tabController.index == 1) _buildFilterChips(userId, theme),
                        _buildSectionTitle(theme),
                        Expanded(child: _buildTabBarView(eventProvider, theme)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            _buildProfessionalFloatingActionButton(theme),
          ],
        ),
      ),
    );
  }

  Widget _buildProfessionalHeader(ThemeData theme) {
    return Container(
      height: _headerHeight,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary,
            theme.colorScheme.primary.withOpacity(0.9),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Professional background pattern
          Positioned(
            top: 0,
            right: 0,
            child: Opacity(
              opacity: 0.08,
              child: Icon(
                Icons.event_note,
                size: _screenWidth * 0.3,
                color: theme.colorScheme.onPrimary,
              ),
            ),
          ),
          // Additional subtle pattern
          Positioned(
            bottom: 0,
            left: 0,
            child: Opacity(
              opacity: 0.05,
              child: Icon(
                Icons.calendar_today,
                size: _screenWidth * 0.2,
                color: theme.colorScheme.onPrimary,
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(_horizontalPadding),
            child: Column(
              children: [
                _buildProfessionalHeaderTitle(theme),
                SizedBox(height: _verticalSpacing),
                Expanded(child: _buildProfessionalTabBar(theme)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfessionalHeaderTitle(ThemeData theme) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(_isSmallScreen ? 8 : 12),
          decoration: BoxDecoration(
            color: theme.colorScheme.onPrimary.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            Icons.event_available, 
            color: theme.colorScheme.onPrimary, 
            size: _isSmallScreen ? 24 : 28
          ),
        ),
        SizedBox(width: _isSmallScreen ? 12 : 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Events',
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: theme.colorScheme.onPrimary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  fontSize: _titleFontSize,
                ),
              ),
              Text(
                'Manage and discover events',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onPrimary.withOpacity(0.8),
                  fontSize: _captionFontSize,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.onPrimary.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: IconButton(
            icon: Icon(
              Icons.tune,
              color: theme.colorScheme.onPrimary,
              size: _isSmallScreen ? 20 : 24
            ),
            onPressed: () => _showProfessionalFilterBottomSheet(context, theme),
            tooltip: 'Filter Events',
          ),
        ),
      ],
    );
  }

  Widget _buildProfessionalTabBar(ThemeData theme) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: _verticalSpacing * 0.5),
      decoration: BoxDecoration(
        color: theme.colorScheme.onPrimary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(_borderRadius),
      ),
      child: Theme(
        data: theme.copyWith(
          tabBarTheme: theme.tabBarTheme.copyWith(
            labelColor: theme.colorScheme.onPrimary,
            unselectedLabelColor: theme.colorScheme.onPrimary.withOpacity(0.7),
            indicatorColor: theme.colorScheme.onPrimary,
            indicatorSize: TabBarIndicatorSize.label,
            labelStyle: TextStyle(
              fontWeight: FontWeight.w600, 
              fontSize: _tabFontSize,
              letterSpacing: 0.3,
            ),
            unselectedLabelStyle: TextStyle(
              fontWeight: FontWeight.w500, 
              fontSize: _tabFontSize,
              letterSpacing: 0.3,
            ),
          ),
        ),
        child: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          indicatorPadding: EdgeInsets.symmetric(horizontal: 8),
          padding: EdgeInsets.symmetric(
            horizontal: _horizontalPadding * 0.3,
            vertical: _verticalSpacing * 0.3,
          ),
          dividerColor: Colors.transparent,
          splashFactory: NoSplash.splashFactory,
          splashBorderRadius: BorderRadius.circular(_borderRadius),
          indicator: UnderlineTabIndicator(
            borderSide: BorderSide(
              width: 2,
              color: theme.colorScheme.onPrimary,
            ),
            insets: EdgeInsets.symmetric(horizontal: 20),
          ),
          tabs: [
            _buildTabWithIcon('Upcoming', Icons.event_available_outlined, Icons.event_available),
            _buildTabWithIcon('All Events', Icons.event_note_outlined, Icons.event_note),
            _buildTabWithIcon('My Events', Icons.my_library_books_outlined, Icons.my_library_books),
            _buildTabWithIcon('Completed', Icons.task_alt_outlined, Icons.task_alt),
            _buildTabWithIcon('Cancelled', Icons.cancel_outlined, Icons.cancel),
            _buildTabWithIcon('Deactivated', Icons.visibility_off_outlined, Icons.visibility_off),
          ],
        ),
      ),
    );
  }

  // Build tab with icon and text for professional appearance
  Widget _buildTabWithIcon(String text, IconData icon, IconData activeIcon) {
    return Tab(
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: _isSmallScreen ? 12 : 16,
          vertical: _isSmallScreen ? 8 : 10,
        ),
        child: Text(
          text,
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }

  Widget _buildActiveFiltersSection(EnhancedEventProvider eventProvider, ThemeData theme) {
    final activeFilters = _getActiveFilters(eventProvider);

    if (activeFilters.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: EdgeInsets.symmetric(horizontal: _horizontalPadding, vertical: _verticalSpacing),
      padding: EdgeInsets.all(_isSmallScreen ? 16 : 20),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withOpacity(0.1),
        borderRadius: BorderRadius.circular(_borderRadius),
        border: Border.all(
          color: theme.colorScheme.primary.withOpacity(0.2),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.filter_alt, 
                  color: theme.colorScheme.onPrimary, 
                  size: _isSmallScreen ? 14 : 16
                ),
              ),
              SizedBox(width: _isSmallScreen ? 8 : 12),
              Text(
                'Active Filters',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: _subtitleFontSize,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: eventProvider.clearAllFilters,
                icon: Icon(
                  Icons.clear, 
                  size: _isSmallScreen ? 14 : 16, 
                  color: theme.colorScheme.error
                ),
                label: Text(
                  'Clear All',
                  style: TextStyle(
                    color: theme.colorScheme.error, 
                    fontSize: _captionFontSize,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.symmetric(
                    horizontal: _isSmallScreen ? 8 : 12, 
                    vertical: _isSmallScreen ? 4 : 6
                  ),
                  minimumSize: Size.zero,
                ),
              ),
            ],
          ),
          SizedBox(height: _verticalSpacing),
          Wrap(
            spacing: _isSmallScreen ? 6 : 8,
            runSpacing: _isSmallScreen ? 4 : 6,
            children: activeFilters.map((filter) => Container(
              padding: EdgeInsets.symmetric(
                horizontal: _isSmallScreen ? 10 : 12, 
                vertical: _isSmallScreen ? 6 : 8
              ),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.primary.withOpacity(0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                filter,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onPrimary,
                  fontWeight: FontWeight.w500,
                  fontSize: _captionFontSize,
                ),
              ),
            )).toList(),
          ),
        ],
      ),
    );
  }

  List<String> _getActiveFilters(EnhancedEventProvider eventProvider) {
    final activeFilters = <String>[];

    if (eventProvider.currentFilter == FilterType.category &&
        eventProvider.selectedCategory.isNotEmpty) {
      activeFilters.add('Category: ${eventProvider.selectedCategory}');
    }
    if (eventProvider.currentFilter == FilterType.skill &&
        eventProvider.selectedSkill.isNotEmpty) {
      activeFilters.add('Skill: ${eventProvider.selectedSkill}');
    }
    if (eventProvider.currentFilter == FilterType.nearby) {
      activeFilters.add('Nearby (${eventProvider.nearbyRadius.toStringAsFixed(1)} km)');
    }
    if (eventProvider.currentFilter == FilterType.recommended) {
      activeFilters.add('Recommended');
    }
    if (eventProvider.currentFilter == FilterType.multiple) {
      if (eventProvider.selectedCategories.isNotEmpty) {
        activeFilters.add('Categories: ${eventProvider.selectedCategories.join(', ')}');
      }
      if (eventProvider.selectedSkills.isNotEmpty) {
        activeFilters.add('Skills: ${eventProvider.selectedSkills.join(', ')}');
      }
    }

    return activeFilters;
  }

  Widget _buildFilterChips(String? userId, ThemeData theme) {
    return Container(
      height: _filterChipHeight,
      margin: EdgeInsets.symmetric(vertical: _verticalSpacing),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: _horizontalPadding),
        children: [
          _buildProfessionalFilterChip('All', FilterType.all, theme),
          SizedBox(width: _isSmallScreen ? 8 : 12),
          _buildProfessionalFilterChip('Nearby', FilterType.nearby, theme),
          SizedBox(width: _isSmallScreen ? 8 : 12),
          _buildProfessionalRecommendedChip(userId, theme),
        ],
      ),
    );
  }

  Widget _buildProfessionalFilterChip(String label, FilterType filterType, ThemeData theme) {
    return Consumer<EnhancedEventProvider>(
      builder: (context, eventProvider, child) {
        final isSelected = eventProvider.currentFilter == filterType;
        return _ProfessionalFilterChip(
          label: label,
          selected: isSelected,
          onTap: () => eventProvider.filterEvents(filterType),
          theme: theme,
          fontSize: _chipFontSize,
          isSmallScreen: _isSmallScreen,
        );
      },
    );
  }

  Widget _buildProfessionalRecommendedChip(String? userId, ThemeData theme) {
    return Consumer<EnhancedEventProvider>(
      builder: (context, eventProvider, child) {
        final isSelected = eventProvider.currentFilter == FilterType.recommended;
        return _ProfessionalFilterChip(
          label: 'Recommended',
          selected: isSelected,
          theme: theme,
          fontSize: _chipFontSize,
          isSmallScreen: _isSmallScreen,
          onTap: () async {
            if (userId != null) {
              try {
                final user = await _userService.loadProfile(userId);
                if (user != null) {
                  eventProvider.loadRecommendedEvents(user.skills);
                }
              } catch (e) {
                debugPrint('Error loading recommended events: $e');
              }
            }
          },
        );
      },
    );
  }

  Widget _buildSectionTitle(ThemeData theme) {
    return Consumer<EnhancedEventProvider>(
      builder: (context, eventProvider, child) {
        if (eventProvider.filteredEvents.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: EdgeInsets.symmetric(horizontal: _horizontalPadding, vertical: _verticalSpacing),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 24,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _getSectionTitle(),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: _subtitleFontSize,
                        letterSpacing: 0.3,
                      ),
                    ),
                    if (_currentPage > 0) ...[
                      SizedBox(height: 4),
                      Text(
                        'Page ${_currentPage + 1}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary.withOpacity(0.7),
                          fontSize: _captionFontSize,
                        ),
                      ),
                    ],
                    if (eventProvider.filteredEvents != null) ...[
                      SizedBox(height: 4),
                      Text(
                        '${eventProvider.filteredEvents!.length} events',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary.withOpacity(0.6),
                          fontSize: _captionFontSize,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              // Pagination navigation buttons
              if (eventProvider.filteredEvents != null && eventProvider.filteredEvents!.length > _pageSize) ...[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: _currentPage > 0 ? _previousPage : null,
                      icon: Icon(
                        Icons.chevron_left,
                        color: _currentPage > 0 
                            ? theme.colorScheme.primary 
                            : theme.colorScheme.onSurface.withOpacity(0.3),
                        size: _isSmallScreen ? 20 : 24,
                      ),
                      tooltip: 'Previous page',
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '${_currentPage + 1}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: _bodyFontSize,
                        ),
                      ),
                    ),
                    if (eventProvider.filteredEvents != null) ...[
                      SizedBox(width: 8),
                      Text(
                        'of ${(eventProvider.filteredEvents!.length / _pageSize).ceil()}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                          fontSize: _captionFontSize,
                        ),
                      ),
                    ],
                    IconButton(
                      onPressed: _hasMoreEvents ? _nextPage : null,
                      icon: Icon(
                        Icons.chevron_right,
                        color: _hasMoreEvents 
                            ? theme.colorScheme.primary 
                            : theme.colorScheme.onSurface.withOpacity(0.3),
                        size: _isSmallScreen ? 20 : 24,
                      ),
                      tooltip: 'Next page',
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  String _getSectionTitle() {
    switch (_tabController.index) {
      case 0: return 'Upcoming Events';
      case 1: return 'All Events';
      case 2: return 'My Events';
      case 3: return 'Completed Events';
      case 4: return 'Cancelled Events';
      case 5: return 'Deactivated Events';
      default: return 'Events';
    }
  }

  Widget _buildTabBarView(EnhancedEventProvider eventProvider, ThemeData theme) {
    return TabBarView(
      controller: _tabController,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _buildEventsList(eventProvider, false, theme), // Upcoming
        _buildEventsList(eventProvider, false, theme), // All Events
        _buildEventsList(eventProvider, true, theme),  // My Events
        _buildEventsList(eventProvider, true, theme),  // Completed
        _buildEventsList(eventProvider, true, theme),  // Cancelled
        _buildEventsList(eventProvider, false, theme), // Deactivated
      ],
    );
  }

  Widget _buildEventsList(EnhancedEventProvider eventProvider, bool showOwnerActions, ThemeData theme) {
    PerformanceMonitor().startOperation('build_events_list');
    
    // Add debug logging to diagnose the issue
    debugPrint('🔍 _buildEventsList - isLoading: ${eventProvider.isLoading}');
    debugPrint('🔍 _buildEventsList - filteredEvents: ${eventProvider.filteredEvents?.length ?? 'null'}');
    debugPrint('🔍 _buildEventsList - currentFilter: ${eventProvider.currentFilter}');
    
    // Check if filtered events is null or empty first
    final allEvents = eventProvider.filteredEvents ?? [];
    
    // Apply pagination to show only current page
    final startIndex = _currentPage * _pageSize;
    final endIndex = startIndex + _pageSize;
    final events = allEvents.sublist(
      startIndex, 
      endIndex > allEvents.length ? allEvents.length : endIndex
    );
    
    // Update hasMoreEvents based on actual data
    if (_hasMoreEvents != (endIndex < allEvents.length)) {
      _hasMoreEvents = endIndex < allEvents.length;
      setState(() {}); // Trigger rebuild to update UI
    }
    
    // Show loading state if we're loading and have no events
    if (eventProvider.isLoading && allEvents.isEmpty) {
      debugPrint('🔍 Showing loading state - isLoading: true, events count: ${events.length}');
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(_borderRadius),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.shadow.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  CircularProgressIndicator(
                    color: theme.colorScheme.primary,
                    strokeWidth: 3,
                  ),
                  SizedBox(height: _verticalSpacing),
                  Text(
                    'Loading events...',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      fontSize: _bodyFontSize,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  SizedBox(height: _verticalSpacing),
                  Text(
                    'Please wait while we fetch your events',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                      fontSize: _captionFontSize,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Check if filtered events is null or empty
    if (events.isEmpty) {
      debugPrint('🔍 Showing empty state - events count: ${events.length}, isLoading: ${eventProvider.isLoading}');
      // If we're not loading and have no events, show empty state
      if (!eventProvider.isLoading) {
        return _buildProfessionalEmptyState(theme);
      } else {
        // If we're loading but have no events, show loading state
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(_borderRadius),
                  boxShadow: [
                    BoxShadow(
                      color: theme.colorScheme.shadow.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    CircularProgressIndicator(
                      color: theme.colorScheme.primary,
                      strokeWidth: 3,
                    ),
                    SizedBox(height: _verticalSpacing),
                    Text(
                      'Loading events...',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                        fontSize: _bodyFontSize,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    SizedBox(height: _verticalSpacing),
                    Text(
                      'Please wait while we fetch your events',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                        fontSize: _captionFontSize,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }
    }

    debugPrint('🔍 Building events list with ${events.length} events');
    
    // Performance optimization: Efficient event caching with size limit
    if (_eventCache.length > 500) {
      _eventCache.clear(); // Clear cache if it gets too large
    }
    
    // Cache only current page events for better memory management
    for (final event in events) {
      if (_eventCache.length < 100) { // Limit cache size
        _eventCache[event.id] = event;
      }
    }

    // Memory optimization: Clear old events if we have too many
    if (events.length > 1000) {
      final eventProvider = Provider.of<EnhancedEventProvider>(context, listen: false);
      eventProvider.clearOldEvents();
    }

    return RefreshIndicator(
      onRefresh: () async {
        debugPrint('🔄 Refresh requested');
        try {
          await _loadEvents();
          // After refresh, reload the current tab
          await _handleTabChange(_tabController.index);
          
          // Memory optimization: Clear old events after refresh
          final eventProvider = Provider.of<EnhancedEventProvider>(context, listen: false);
          if (eventProvider.events.length > 1000) {
            eventProvider.clearOldEvents();
          }
          
          debugPrint('🔄 Refresh completed successfully');
        } catch (e) {
          debugPrint('❌ Refresh failed: $e');
        }
      },
      color: theme.colorScheme.primary,
      backgroundColor: theme.colorScheme.surface,
      child: ListView.builder(
        controller: _scrollController,
        padding: EdgeInsets.fromLTRB(
          _horizontalPadding, 
          _verticalSpacing, 
          _horizontalPadding, 
          _isSmallScreen ? 100 : 120
        ),
        itemCount: events.length + (_hasMoreEvents ? 1 : 0), // +1 for loading indicator or end message
        // Performance optimization: Optimized ListView settings
        cacheExtent: 800, // Increased for better scrolling performance
        addAutomaticKeepAlives: false, // Better memory management
        addRepaintBoundaries: true, // Prevent unnecessary repaints
        addSemanticIndexes: false, // Disable semantic indexing for better performance
        // Performance optimization: Use custom scroll physics
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        itemBuilder: (context, index) {
          // Show loading indicator or end message at the end for pagination
          if (index == events.length) {
            if (_hasMoreEvents) {
              return _buildPaginationLoadingIndicator(theme);
            } else {
              return _buildEndOfListMessage(theme);
            }
          }

          // Additional safety check for index bounds
          if (index >= events.length) {
            debugPrint('🔍 Index out of bounds: $index >= ${events.length}');
            return const SizedBox.shrink();
          }

          final event = events[index];
          debugPrint('🔍 Building event card for: ${event.title} (index: $index)');
          
          // Performance optimization: Use RepaintBoundary for better rendering
          return RepaintBoundary(
            key: ValueKey('event_${event.id}_$index'),
            child: Padding(
              padding: EdgeInsets.only(bottom: _verticalSpacing),
              child: PerformanceWidget(
                widgetName: 'event_card_${event.id}',
                child: EnhancedEventCard(
                  event: event,
                  showOwnerActions: showOwnerActions,
                  onTap: () {
                    debugPrint('🔍 Event tapped: ${event.title}');
                    SafeContext.of(context).navigateToNamed(
                      AppRoutes.eventDetails,
                      arguments: event,
                    );
                  },
                  onEdit: showOwnerActions ? () {
                    debugPrint('🔍 Edit event tapped: ${event.title}');
                    _editEvent(event);
                  } : null,
                  onDelete: showOwnerActions ? () {
                    debugPrint('🔍 Delete event tapped: ${event.title}');
                    _deleteEvent(event.id);
                  } : null,
                  onCancel: showOwnerActions ? () {
                    debugPrint('🔍 Cancel event tapped: ${event.title}');
                    _cancelEvent(event.id);
                  } : null,
                ),
              ),
            ),
          );
        },
      ),
    );
    
    debugPrint('🔍 Events list built successfully');
    PerformanceMonitor().endOperation('build_events_list');
  }

  Widget _buildEndOfListMessage(ThemeData theme) {
    return Container(
      padding: EdgeInsets.all(_verticalSpacing),
      margin: EdgeInsets.symmetric(horizontal: _horizontalPadding),
      child: Center(
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                Icons.check_circle_outline,
                color: theme.colorScheme.primary,
                size: _isSmallScreen ? 24 : 28,
              ),
            ),
            SizedBox(height: _verticalSpacing / 2),
            Text(
              'You\'ve reached the end',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
                fontSize: _bodyFontSize,
              ),
            ),
            SizedBox(height: _verticalSpacing / 4),
            Text(
              'All events have been loaded',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
                fontSize: _captionFontSize,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfessionalEmptyState(ThemeData theme) {
    String message;
    String subtitle;
    IconData icon;

    switch (_tabController.index) {
      case 0:
        message = 'No upcoming events';
        subtitle = 'Check back later for new upcoming events';
        icon = Icons.event_available;
        break;
      case 1:
        message = 'No events found';
        subtitle = 'Try changing your filters or create a new event';
        icon = Icons.event_busy;
        break;
      case 2:
        message = 'No events created yet';
        subtitle = 'Create your first event to get started';
        icon = Icons.add_circle_outline;
        break;
      case 3:
        message = 'No completed events';
        subtitle = 'Your completed events will appear here';
        icon = Icons.event_note;
        break;
      case 4:
        message = 'No cancelled events';
        subtitle = 'Your cancelled events will appear here';
        icon = Icons.event_busy;
        break;
      case 5:
        message = 'No deactivated events';
        subtitle = 'Events deactivated by admin will appear here';
        icon = Icons.visibility_off;
        break;
      default:
        message = 'No events found';
        subtitle = 'Try changing your filters';
        icon = Icons.event_busy;
    }

    return Center(
      child: Padding(
        padding: EdgeInsets.all(_horizontalPadding),
        child: Container(
          padding: EdgeInsets.all(_isSmallScreen ? 32 : 40),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(_borderRadius),
            border: Border.all(
              color: theme.colorScheme.outline.withOpacity(0.2),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: theme.colorScheme.shadow.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(_isSmallScreen ? 16 : 20),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(50),
                ),
                child: Icon(
                  icon, 
                  size: _isSmallScreen ? 40 : 48, 
                  color: theme.colorScheme.primary
                ),
              ),
              SizedBox(height: _verticalSpacing),
              Text(
                message,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: _subtitleFontSize,
                  letterSpacing: 0.3,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: _verticalSpacing / 2),
              Text(
                subtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                  fontSize: _bodyFontSize,
                  fontWeight: FontWeight.w400,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfessionalFloatingActionButton(ThemeData theme) {
    return Positioned(
      bottom: _isSmallScreen ? 16 : 20,
      right: _isSmallScreen ? 16 : 20,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(50),
          boxShadow: [
            BoxShadow(
              color: theme.colorScheme.primary.withOpacity(0.3),
              blurRadius: 20,
              offset: const Offset(0, 8),
              spreadRadius: 0,
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(50),
            onTap: () async {
              // Navigate to create event and wait for result
              final result = await SafeContext.of(context).navigateToNamedAsync(AppRoutes.createEvent);

              // If event was created successfully, refresh the current tab
              if (result == true) {
                _handleTabChange(_tabController.index);
              }
            },
            splashColor: theme.colorScheme.primary.withOpacity(0.2),
            highlightColor: theme.colorScheme.primary.withOpacity(0.1),
            child: Container(
              width: _isSmallScreen ? 56 : 64,
              height: _isSmallScreen ? 56 : 64,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.primary,
                    theme.colorScheme.primary.withOpacity(0.8),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(50),
                border: Border.all(
                  color: theme.colorScheme.onPrimary.withOpacity(0.3),
                  width: 1.5,
                ),
              ),
              child: Icon(
                Icons.add_rounded,
                color: theme.colorScheme.onPrimary,
                size: _isSmallScreen ? 28 : 32,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Event management methods with direct edit link
  Future<void> _editEvent(Event event) async {
    final updated = await SafeContext.of(context).navigateToNamedAsync(
      AppRoutes.editEventArtist,
      arguments: event,
    );

    if (updated == true) {
      // Refresh current tab after edit
      _handleTabChange(_tabController.index);
    }
  }

  Future<void> _deleteEvent(String eventId) async {
    final theme = Theme.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.dialogBackgroundColor,
        title: Text(
          'Delete Event', 
          style: theme.textTheme.headlineSmall?.copyWith(
            fontSize: _isSmallScreen ? 18 : 20,
          )
        ),
        content: Text(
          'Are you sure you want to delete this event? This action cannot be undone.',
          style: theme.textTheme.bodyMedium?.copyWith(
            fontSize: _isSmallScreen ? 14 : 16,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel', 
              style: TextStyle(
                color: theme.colorScheme.primary,
                fontSize: _isSmallScreen ? 14 : 16,
              )
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
            ),
            child: Text(
              'Delete',
              style: TextStyle(fontSize: _isSmallScreen ? 14 : 16),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final eventProvider = Provider.of<EnhancedEventProvider>(context, listen: false);
        await eventProvider.deleteEvent(eventId);
        if (mounted) {
          SafeContext.safeShowSnackBar(context, 'Event deleted successfully');
          // Refresh current tab after delete
          _handleTabChange(_tabController.index);
        }
      } catch (e) {
        if (mounted) {
          SafeContext.safeShowSnackBar(context, 'Error deleting event: $e');
        }
      }
    }
  }

  Future<void> _cancelEvent(String eventId) async {
    final theme = Theme.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.dialogBackgroundColor,
        title: Text(
          'Cancel Event', 
          style: theme.textTheme.headlineSmall?.copyWith(
            fontSize: _isSmallScreen ? 18 : 20,
          )
        ),
        content: Text(
          'Are you sure you want to cancel this event? Attendees will be notified.',
          style: theme.textTheme.bodyMedium?.copyWith(
            fontSize: _isSmallScreen ? 14 : 16,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'No', 
              style: TextStyle(
                color: theme.colorScheme.primary,
                fontSize: _isSmallScreen ? 14 : 16,
              )
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: Text(
              'Cancel Event',
              style: TextStyle(fontSize: _isSmallScreen ? 14 : 16),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final eventProvider = Provider.of<EnhancedEventProvider>(context, listen: false);
        await eventProvider.cancelEvent(eventId);
        if (mounted) {
          SafeContext.safeShowSnackBar(context, 'Event cancelled successfully');
          // Refresh current tab after cancel
          _handleTabChange(_tabController.index);
        }
      } catch (e) {
        if (mounted) {
          SafeContext.safeShowSnackBar(context, 'Error cancelling event: $e');
        }
      }
    }
  }

  void _showProfessionalFilterBottomSheet(BuildContext context, ThemeData theme) {
    final eventProvider = Provider.of<EnhancedEventProvider>(context, listen: false);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(_borderRadius)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => DraggableScrollableSheet(
          initialChildSize: _isSmallScreen ? 0.8 : 0.7,
          minChildSize: _isSmallScreen ? 0.4 : 0.3,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) => Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(_borderRadius)),
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.shadow.withOpacity(0.1),
                  blurRadius: 20,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: SingleChildScrollView(
              controller: scrollController,
              child: Padding(
                padding: EdgeInsets.only(
                  left: _horizontalPadding,
                  right: _horizontalPadding,
                  top: _verticalSpacing * 2,
                  bottom: MediaQuery.of(context).viewInsets.bottom + _verticalSpacing * 2,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Professional drag handle
                    Center(
                      child: Container(
                        width: _isSmallScreen ? 40 : 50,
                        height: 4,
                        margin: EdgeInsets.only(bottom: _verticalSpacing * 2),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.outline.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    // Professional title
                    Center(
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Filter Events',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: _subtitleFontSize,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: _verticalSpacing * 2),
                    // Categories
                    _buildProfessionalFilterSection('Category', _categories, eventProvider, FilterType.category, theme),
                    SizedBox(height: _verticalSpacing * 2),
                    // Skills
                    _buildProfessionalFilterSection('Skills', _skills, eventProvider, FilterType.skill, theme),
                    SizedBox(height: _verticalSpacing * 2),
                    // Multiple filters section
                    _buildProfessionalMultipleFiltersSection(eventProvider, setState, theme),
                    SizedBox(height: _verticalSpacing * 2),
                    // Action buttons
                    _buildProfessionalFilterActionButtons(eventProvider, theme),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfessionalFilterSection(String title, List<String> items, EnhancedEventProvider eventProvider, FilterType filterType, ThemeData theme) {
    return Container(
      padding: EdgeInsets.all(_isSmallScreen ? 16 : 20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(_borderRadius),
        border: Border.all(
          color: theme.colorScheme.outline.withOpacity(0.1),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  filterType == FilterType.category ? Icons.category : Icons.psychology,
                  color: theme.colorScheme.onPrimary,
                  size: _isSmallScreen ? 14 : 16,
                ),
              ),
              SizedBox(width: 12),
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: _subtitleFontSize,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
          SizedBox(height: _verticalSpacing),
          _ProfessionalChipGrid(
            items: items,
            theme: theme,
            fontSize: _chipFontSize,
            isSmallScreen: _isSmallScreen,
            isSelected: (item) => filterType == FilterType.category
                ? eventProvider.currentFilter == FilterType.category && eventProvider.selectedCategory == item
                : eventProvider.currentFilter == FilterType.skill && eventProvider.selectedSkill == item,
            onTap: (item) {
              if (filterType == FilterType.category) {
                eventProvider.filterEvents(FilterType.category, category: item);
              } else {
                eventProvider.filterEvents(FilterType.skill, skill: item);
              }
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildProfessionalMultipleFiltersSection(EnhancedEventProvider eventProvider, StateSetter setState, ThemeData theme) {
    return Container(
      padding: EdgeInsets.all(_isSmallScreen ? 16 : 20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(_borderRadius),
        border: Border.all(
          color: theme.colorScheme.outline.withOpacity(0.1),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.filter_list,
                  color: theme.colorScheme.onPrimary,
                  size: _isSmallScreen ? 14 : 16,
                ),
              ),
              SizedBox(width: 12),
              Text(
                'Multiple Filters',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: _subtitleFontSize,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
          SizedBox(height: _verticalSpacing),
          Text(
            'Select multiple categories and skills',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.6),
              fontSize: _bodyFontSize,
              fontWeight: FontWeight.w400,
            ),
          ),
          SizedBox(height: _verticalSpacing),
          // Multiple categories
          Row(
            children: [
              Icon(
                Icons.category,
                size: _isSmallScreen ? 16 : 18,
                color: theme.colorScheme.primary,
              ),
              SizedBox(width: 8),
              Text(
                'Categories',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: _bodyFontSize,
                ),
              ),
            ],
          ),
          SizedBox(height: _verticalSpacing),
          _ProfessionalChipGrid(
            items: _categories,
            theme: theme,
            fontSize: _chipFontSize,
            isSmallScreen: _isSmallScreen,
            isSelected: (category) => eventProvider.selectedCategories.contains(category),
            onTap: (category) {
              setState(() => eventProvider.toggleCategorySelection(category));
            },
          ),
          SizedBox(height: _verticalSpacing),
          // Multiple skills
          Row(
            children: [
              Icon(
                Icons.psychology,
                size: _isSmallScreen ? 16 : 18,
                color: theme.colorScheme.primary,
              ),
              SizedBox(width: 8),
              Text(
                'Skills',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: _bodyFontSize,
                ),
              ),
            ],
          ),
          SizedBox(height: _verticalSpacing),
          _ProfessionalChipGrid(
            items: _skills,
            theme: theme,
            fontSize: _chipFontSize,
            isSmallScreen: _isSmallScreen,
            isSelected: (skill) => eventProvider.selectedSkills.contains(skill),
            onTap: (skill) {
              setState(() => eventProvider.toggleSkillSelection(skill));
            },
          ),
        ],
      ),
    );
  }

  Widget _buildProfessionalFilterActionButtons(EnhancedEventProvider eventProvider, ThemeData theme) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_borderRadius),
            boxShadow: [
              BoxShadow(
                color: theme.colorScheme.primary.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ElevatedButton(
            onPressed: () {
              eventProvider.applyMultipleFilters();
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_borderRadius)),
              padding: EdgeInsets.symmetric(
                vertical: _isSmallScreen ? 16 : 18,
                horizontal: _horizontalPadding,
              ),
              elevation: 0,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.check_circle,
                  size: _isSmallScreen ? 18 : 20,
                  color: theme.colorScheme.onPrimary,
                ),
                SizedBox(width: 8),
                Text(
                  'Apply Multiple Filters',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: _bodyFontSize,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: _verticalSpacing),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_borderRadius),
            border: Border.all(
              color: theme.colorScheme.outline.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: OutlinedButton(
            onPressed: () {
              eventProvider.clearAllFilters();
              Navigator.pop(context);
            },
            style: OutlinedButton.styleFrom(
              side: BorderSide.none,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_borderRadius)),
              padding: EdgeInsets.symmetric(
                vertical: _isSmallScreen ? 16 : 18,
                horizontal: _horizontalPadding,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.refresh,
                  size: _isSmallScreen ? 18 : 20,
                  color: theme.colorScheme.primary,
                ),
                SizedBox(width: 8),
                Text(
                  'Reset Filters',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: _bodyFontSize,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// Custom painter for header wave
class _HeaderWavePainter extends CustomPainter {
  final Color backgroundColor;

  _HeaderWavePainter(this.backgroundColor);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(size.width * 0.5, 40, size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Professional filter chip with enhanced design
class _ProfessionalFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final ThemeData theme;
  final double fontSize;
  final bool isSmallScreen;

  const _ProfessionalFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.theme,
    this.fontSize = 14.0,
    required this.isSmallScreen,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        color: selected 
            ? theme.colorScheme.primary 
            : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(
          color: selected 
              ? theme.colorScheme.primary 
              : theme.colorScheme.outline.withOpacity(0.3),
          width: selected ? 2 : 1,
        ),
        boxShadow: selected ? [
          BoxShadow(
            color: theme.colorScheme.primary.withOpacity(0.4),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ] : [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(25),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isSmallScreen ? 16 : 20, 
              vertical: isSmallScreen ? 10 : 12
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected) ...[
                  Container(
                    padding: EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.onPrimary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.check, 
                      color: theme.colorScheme.primary, 
                      size: isSmallScreen ? 12 : 14
                    ),
                  ),
                  SizedBox(width: 8),
                ],
                Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: selected 
                        ? theme.colorScheme.onPrimary 
                        : theme.colorScheme.onSurface,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    fontSize: fontSize,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Professional chip grid with enhanced spacing and layout
class _ProfessionalChipGrid extends StatelessWidget {
  final List<String> items;
  final bool Function(String) isSelected;
  final void Function(String) onTap;
  final ThemeData theme;
  final double fontSize;
  final bool isSmallScreen;

  const _ProfessionalChipGrid({
    required this.items,
    required this.isSelected,
    required this.onTap,
    required this.theme,
    this.fontSize = 14.0,
    required this.isSmallScreen,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: isSmallScreen ? 10 : 12,
      runSpacing: isSmallScreen ? 8 : 10,
      children: items.map((item) => _ProfessionalFilterChip(
        label: item,
        selected: isSelected(item),
        onTap: () => onTap(item),
        theme: theme,
        fontSize: fontSize,
        isSmallScreen: isSmallScreen,
      )).toList(),
    );
  }
}

// Legacy chip grid for backward compatibility
class _ChipGrid extends StatelessWidget {
  final List<String> items;
  final bool Function(String) isSelected;
  final void Function(String) onTap;
  final ThemeData theme;
  final double fontSize;
  final bool isSmallScreen;

  const _ChipGrid({
    required this.items,
    required this.isSelected,
    required this.onTap,
    required this.theme,
    this.fontSize = 14.0,
    required this.isSmallScreen,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: items.map((item) => _ProfessionalFilterChip(
        label: item,
        selected: isSelected(item),
        onTap: () => onTap(item),
        theme: theme,
        fontSize: fontSize,
        isSmallScreen: isSmallScreen,
      )).toList(),
    );
  }
}
