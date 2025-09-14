import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_event/models/artist_profile.dart';
import 'package:final_event/models/chat.dart';
import 'package:final_event/models/user_role.dart';
import 'package:final_event/services/artist_profile_service.dart';
import 'package:final_event/services/chat_service.dart';
import '../../providers/SimpleSubscriptionProvider.dart';
import '../../providers/auth_provider.dart';
import 'package:final_event/config/app_routes.dart';
import '../../widgets/common/app_drawer.dart';
import '../../providers/profile_provider.dart';
import 'dart:async';
import 'dart:async' show unawaited;
import '../../utils/safe_context.dart';
import '../../utils/print_cleanup.dart';

import '../simple_subscription_screen.dart';

class AllUsersScreen extends StatefulWidget {
  const AllUsersScreen({super.key});

  @override
  State<AllUsersScreen> createState() => _AllUsersScreenState();
}

class _AllUsersScreenState extends State<AllUsersScreen> {
  final ArtistProfileService _profileService = ArtistProfileService();
  final ChatService _chatService = ChatService();
  final ScrollController _scrollController = ScrollController();

  List<ArtistProfile> _allProfiles = [];
  List<ArtistProfile> _filteredProfiles = [];
  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = true;
  String? _error;
  bool _hasInitialized = false; // Track if data has been loaded initially

  // Pagination support (following project pattern)
  bool _isLoadingMore = false;
  bool _hasMoreProfiles = true;

  // Debouncing for scroll-based loading
  bool _isScrollLoading = false;
  Timer? _scrollDebounceTimer;

  // Debouncing for search-based loading
  Timer? _searchDebounceTimer;

  @override
  void initState() {
    super.initState();
    // Defer profile loading to avoid setState during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeProfiles();
    });
    _searchController.addListener(_filterProfiles);
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _scrollDebounceTimer?.cancel();
    _searchDebounceTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Only sync if data has actually changed and we're not loading
    if (_hasInitialized && !_isLoading) {
      final profileProvider = context.read<ProfileProvider>();
      final providerProfiles = profileProvider.paginatedProfiles;
      
      // More efficient comparison - check if data actually changed
      if (providerProfiles.isNotEmpty && 
          (_allProfiles.length != providerProfiles.length ||
           _hasMoreProfiles != profileProvider.hasMoreProfiles)) {
        // Only update if there are actual changes
        _allProfiles = providerProfiles;
        _filteredProfiles = providerProfiles;
        _hasMoreProfiles = profileProvider.hasMoreProfiles;
        // Avoid setState if not mounted
        if (mounted) {
          setState(() {});
        }
        PrintCleanup.log('Synced with provider data. Count: ${_allProfiles.length}');
      }
    }
  }

  Future<void> _initializeProfiles() async {
    // Check if we already have data loaded
    final profileProvider = context.read<ProfileProvider>();
    
    if (profileProvider.paginatedProfiles.isNotEmpty && !_hasInitialized) {
      // Use existing data from provider
      setState(() {
        _allProfiles = profileProvider.paginatedProfiles;
        _filteredProfiles = profileProvider.paginatedProfiles;
        _hasMoreProfiles = profileProvider.hasMoreProfiles;
        _isLoading = false;
        _hasInitialized = true;
      });
      PrintCleanup.log('Using cached profiles. Count: ${_allProfiles.length}');
      return;
    }

    // Load fresh data only if needed
    await _loadProfiles();
  }

  Future<void> _loadProfiles() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final profileProvider = context.read<ProfileProvider>();

      // Only reset pagination if we don't have any data
      if (profileProvider.paginatedProfiles.isEmpty) {
        profileProvider.resetPagination();
      }
      
      PrintCleanup.log('Loading initial profiles');
      
      await profileProvider.loadProfilesPaginated();

      setState(() {
        _allProfiles = profileProvider.paginatedProfiles;
        _filteredProfiles = profileProvider.paginatedProfiles;
        _hasMoreProfiles = profileProvider.hasMoreProfiles;
        _isLoading = false;
        _hasInitialized = true;
      });
      
      PrintCleanup.log('Initial load complete. Count: ${_allProfiles.length}, Has more: $_hasMoreProfiles');
    } catch (e) {
      setState(() {
        _error = 'Failed to load profiles: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _refreshProfiles() async {
    final profileProvider = context.read<ProfileProvider>();
    profileProvider.resetPagination();
    _hasInitialized = false; // Reset initialization flag for fresh load
    await _loadProfiles();
  }

  Future<void> _loadMoreProfiles() async {
    if (_isLoadingMore || !_hasMoreProfiles) {
      PrintCleanup.log('Skipping load more - isLoadingMore: $_isLoadingMore, hasMore: $_hasMoreProfiles');
      return;
    }

    setState(() {
      _isLoadingMore = true;
    });

    try {
      final profileProvider = context.read<ProfileProvider>();
      final currentCount = _allProfiles.length;
      PrintCleanup.log('Loading more profiles. Current count: $currentCount');
      
      await profileProvider.loadMoreProfiles();

      final newCount = profileProvider.paginatedProfiles.length;
      PrintCleanup.log('Provider returned ${newCount} total profiles');
      
      // Check for duplicates
      final uniqueIds = profileProvider.paginatedProfiles.map((p) => p.userId).toSet();
      if (uniqueIds.length != newCount) {
        PrintCleanup.logWarning('Duplicate profiles detected! Expected: $newCount, Unique: ${uniqueIds.length}');
      }

      setState(() {
        _allProfiles = profileProvider.paginatedProfiles;
        _filteredProfiles = profileProvider.paginatedProfiles;
        _hasMoreProfiles = profileProvider.hasMoreProfiles;
        _isLoadingMore = false;
        _isScrollLoading = false; // Reset scroll loading state
      });
      
      PrintCleanup.log('Updated profiles. New count: ${_allProfiles.length}, Has more: $_hasMoreProfiles');
    } catch (e) {
              PrintCleanup.logError('Loading more profiles', e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading more profiles: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      setState(() {
        _isLoadingMore = false;
        _isScrollLoading = false; // Reset scroll loading state on error too
      });
    }
  }

  // Optimized filter profiles with better performance
  void _filterProfiles() {
    final query = _searchController.text.toLowerCase();
    final currentUserId = context.read<AuthProviderAuth>().user?.uid;

    // Use a more efficient filtering approach
    if (query.isEmpty) {
      // Avoid unnecessary setState if filtered list is already correct
      final filtered = _allProfiles.where((profile) => profile.userId != currentUserId).toList();
      if (_filteredProfiles.length != filtered.length) {
        setState(() {
          _filteredProfiles = filtered;
        });
      }
      return;
    }

    // Debounce the search to improve performance
    _searchDebounceTimer?.cancel();
    _searchDebounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        // Pre-compute search terms for better performance
        final searchTerms = query.split(' ').where((term) => term.isNotEmpty).toList();
        
        setState(() {
          _filteredProfiles = _allProfiles.where((profile) {
            if (profile.userId == currentUserId) return false;
            
            // More efficient string matching
            final name = '${profile.firstName} ${profile.lastName}'.toLowerCase();
            final email = profile.email.toLowerCase();
            final title = profile.summary?.title?.toLowerCase() ?? '';
            
            // Check if all search terms are found in any field
            return searchTerms.every((term) => 
              name.contains(term) || email.contains(term) || title.contains(term)
            );
          }).toList();
        });
      }
    });
  }

  void _viewProfile(ArtistProfile profile) async {
    // Navigate immediately without waiting for data (following project pattern)
    SafeContext.of(context).navigateToNamed(
      AppRoutes.userProfile,
      arguments: profile.userId,
    );

    // Load data in the background after navigation (following project pattern)
    final currentUserId = context.read<AuthProviderAuth>().user?.uid;
    if (currentUserId != null) {
      // Load data in background without blocking UI using unawaited
      unawaited(_loadProfileDataInBackground(context, profile.userId, currentUserId));
    }
  }

  /// Loads profile data in the background (following project pattern)
  Future<void> _loadProfileDataInBackground(BuildContext context, String profileUserId, String currentUserId) async {
    try {
      final userRole = context.read<AuthProviderAuth>().userRole;
      final userRoleStr = userRole?.value ?? 'client';

      // Load profile data
      await context.read<ProfileProvider>().preloadSelectedProfile(profileUserId);
      
      // Only initialize subscription for non-admin users
      if (userRole != UserRole.admin) {
        await _initializeSubscriptionProvider(context, currentUserId, userRoleStr);
      }
    } catch (e) {
      // Show error if context is still mounted
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading profile data: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _initializeSubscriptionProvider(BuildContext context, String userId, String userRole) async {
    try {
      final subscriptionProvider = context.read<SimpleSubscriptionProvider>();

      // Initialize if not already done
      if (!subscriptionProvider.hasActiveSubscription && subscriptionProvider.error == null) {
        await subscriptionProvider.initialize(userId, userRole);
      }
    } catch (e) {
      debugPrint('Error initializing subscription provider: $e');
    }
  }

  Future<void> _connectWithUser(ArtistProfile profile) async {
    final currentUserId = context.read<AuthProviderAuth>().user?.uid;
    if (currentUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to chat with users')),
      );
      return;
    }

    // Check if user is admin first
    final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
    final userRole = authProvider.userRole;
    
    if (userRole == UserRole.admin) {
      // Admin has direct access to chat
      // Proceed with chat creation
    } else {

    }

    try {
      // Proceed with chat creation if subscription is active
      final userChats = await _chatService.getUserChats(currentUserId).first;
      final existingChat = userChats.firstWhere(
            (chat) =>
        chat.type == ChatType.direct &&
            chat.participants.length == 2 &&
            chat.participants.contains(profile.userId) &&
            chat.participants.contains(currentUserId),
        orElse: () => Chat(
          id: '',
          name: '',
          type: ChatType.direct,
          participants: [],
          createdBy: '',
          createdAt: DateTime.now(),
        ),
      );

      if (existingChat.id.isNotEmpty) {
        if (mounted) {
          SafeContext.of(context).navigateToNamed(
            AppRoutes.chatRoom,
            arguments: existingChat,
          );
        }
      } else {
        final chat = await _chatService.createChat(
          name: '${profile.firstName} ${profile.lastName}',
          type: ChatType.direct,
          participants: [currentUserId, profile.userId],
          createdBy: currentUserId,
        );

        if (mounted) {
          SafeContext.of(context).navigateToNamed(
            AppRoutes.chatRoom,
            arguments: chat,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error connecting with user: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showSubscriptionRequiredDialog(ArtistProfile profile) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.chat, color: Theme.of(context).primaryColor),
            const SizedBox(width: 8),
            const Text('Chat Feature Locked'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'You need a premium subscription to chat with ${profile.firstName} ${profile.lastName}.',
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.star, color: Theme.of(context).primaryColor, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        'Premium Benefits:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text('• Unlimited chat conversations', style: TextStyle(fontSize: 14)),
                  const Text('• Connect with all users', style: TextStyle(fontSize: 14)),
                  const Text('• Group chats and broadcasts', style: TextStyle(fontSize: 14)),
                  const Text('• Priority support', style: TextStyle(fontSize: 14)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Maybe Later'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              _navigateToSubscription();
            },
            icon: const Icon(Icons.star, size: 18),
            label: const Text('Subscribe Now'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToSubscription() {
    final authProvider = context.read<AuthProviderAuth>();
    final userId = authProvider.user?.uid ?? '';
    final userRole = authProvider.userRole?.value ?? 'client';

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SimpleSubscriptionScreen(
          userId: userId,
          userRole: userRole,
        ),
      ),
    );
  }

  // Optimized scroll-based loading with better performance
  void _onScroll() {
    // Cancel any existing timer to prevent multiple calls
    _scrollDebounceTimer?.cancel();

    // Only trigger if we're near the bottom and not already loading
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 300 && // Increased threshold for better UX
        !_isScrollLoading &&
        !_isLoadingMore &&
        _hasMoreProfiles) {

      // Set loading state immediately to prevent multiple calls
      _isScrollLoading = true;

      // Use a shorter debounce time for better responsiveness
      _scrollDebounceTimer = Timer(const Duration(milliseconds: 150), () {
        if (mounted && _isScrollLoading) {
          _loadMoreProfiles();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.read<AuthProviderAuth>().user?.uid;
    final currentUserRole = context.read<AuthProviderAuth>().userRole;
    final theme = Theme.of(context);
    final profileProvider = context.watch<ProfileProvider>();

    return SafeArea(
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        drawer: const AppDrawer(),
        appBar: AppBar(
          elevation: 0,
          backgroundColor: theme.primaryColor,
          foregroundColor: Colors.white,
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: const Icon(
                  Icons.people_alt_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'All Users',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: -0.5,
                    ),
                  ),
                  Text(
                    'Connect with professionals',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Colors.white70,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            Container(
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: IconButton(
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: Colors.white,
                  size: 22,
                ),
                onPressed: _refreshProfiles,
                tooltip: 'Refresh',
              ),
            ),
          ],
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFF8FAFC),
                Color(0xFFFFFFFF),
                Color(0xFFF8FAFC),
              ],
              stops: [0.0, 0.3, 1.0],
            ),
          ),
          child: Column(
            children: [
              // Enhanced search section
              Container(
                margin: const EdgeInsets.all(20),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1E293B).withOpacity(0.08),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                  border: Border.all(
                    color: const Color(0xFFF1F5F9),
                    width: 1,
                  ),
                ),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search professionals...',
                        hintStyle: TextStyle(
                          color: const Color(0xFF94A3B8),
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                        prefixIcon: Container(
                          margin: const EdgeInsets.all(8),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.search_rounded,
                            color: theme.primaryColor,
                            size: 20,
                          ),
                        ),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? Container(
                                margin: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: IconButton(
                                  icon: Icon(
                                    Icons.clear_rounded,
                                    color: const Color(0xFF64748B),
                                    size: 20,
                                  ),
                                  onPressed: () {
                                    _searchController.clear();
                                    _filterProfiles();
                                  },
                                ),
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: const Color(0xFFE2E8F0),
                            width: 1.5,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: const Color(0xFFE2E8F0),
                            width: 1.5,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: theme.primaryColor,
                            width: 2,
                          ),
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 18,
                        ),
                      ),
                    ),
                    // Enhanced pagination info
                    if (!_isLoading && profileProvider.totalCount > 0)
                      Container(
                        margin: const EdgeInsets.only(top: 20),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              theme.primaryColor.withOpacity(0.05),
                              theme.primaryColor.withOpacity(0.02),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: theme.primaryColor.withOpacity(0.1),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: theme.primaryColor.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    Icons.info_outline_rounded,
                                    size: 16,
                                    color: theme.primaryColor,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  'Showing ${_filteredProfiles.length} of ${profileProvider.totalCount} users',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: const Color(0xFF475569),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            if (profileProvider.totalPages > 1)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      theme.primaryColor,
                                      theme.primaryColor.withOpacity(0.8),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: theme.primaryColor.withOpacity(0.3),
                                      blurRadius: 8,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  'Page ${profileProvider.currentPage} of ${profileProvider.totalPages}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: _isLoading
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(32),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF1E293B).withOpacity(0.08),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ],
                            border: Border.all(
                              color: const Color(0xFFF1F5F9),
                              width: 1,
                            ),
                          ),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      theme.primaryColor.withOpacity(0.1),
                                      theme.primaryColor.withOpacity(0.05),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: theme.primaryColor.withOpacity(0.2),
                                    width: 2,
                                  ),
                                ),
                                child: CircularProgressIndicator(
                                  valueColor: AlwaysStoppedAnimation<Color>(theme.primaryColor),
                                  strokeWidth: 3,
                                ),
                              ),
                              const SizedBox(height: 24),
                              Text(
                                'Loading Professionals',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF1E293B),
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Please wait while we fetch the latest profiles...',
                                style: TextStyle(
                                  fontSize: 15,
                                  color: const Color(0xFF64748B),
                                  fontWeight: FontWeight.w500,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                : _error != null
                ? Center(
                    child: Container(
                      margin: const EdgeInsets.all(32),
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF1E293B).withOpacity(0.08),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                        border: Border.all(
                          color: const Color(0xFFF1F5F9),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  const Color(0xFFFEE2E2),
                                  const Color(0xFFFEF2F2),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFFECACA),
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              Icons.error_outline_rounded,
                              size: 48,
                              color: const Color(0xFFDC2626),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'Oops! Something went wrong',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF1E293B),
                              letterSpacing: -0.5,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            style: TextStyle(
                              color: const Color(0xFF64748B),
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  theme.primaryColor,
                                  theme.primaryColor.withOpacity(0.8),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: theme.primaryColor.withOpacity(0.3),
                                  blurRadius: 12,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: ElevatedButton.icon(
                              onPressed: _refreshProfiles,
                              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                              label: const Text(
                                'Try Again',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : _filteredProfiles.isEmpty
                ? Center(
                    child: Container(
                      margin: const EdgeInsets.all(32),
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF1E293B).withOpacity(0.08),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                        border: Border.all(
                          color: const Color(0xFFF1F5F9),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  const Color(0xFFF1F5F9),
                                  const Color(0xFFF8FAFC),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              Icons.search_off_rounded,
                              size: 48,
                              color: const Color(0xFF94A3B8),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'No Professionals Found',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF1E293B),
                              letterSpacing: -0.5,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Try adjusting your search criteria or check back later for new professionals.',
                            style: TextStyle(
                              color: const Color(0xFF64748B),
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                    : RefreshIndicator(
                  onRefresh: _refreshProfiles,
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _filteredProfiles.length + (_hasMoreProfiles ? 1 : 0),
                    // Optimize scroll performance
                    cacheExtent: 1000, // Increased cache for smoother scrolling
                    addAutomaticKeepAlives: false, // Disable automatic keep-alive for better performance
                    addRepaintBoundaries: true, // Add repaint boundaries for better performance
                    // Additional performance optimizations
                    physics: const AlwaysScrollableScrollPhysics(),
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    itemBuilder: (context, index) {
                      // Show loading indicator at the end when loading more
                      if (index == _filteredProfiles.length) {
                        return _hasMoreProfiles
                            ? Padding(
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                child: Center(
                                  child: _isLoadingMore
                                      ? Column(
                                          children: [
                                            const CircularProgressIndicator(),
                                            const SizedBox(height: 8),
                                            Text(
                                              'Loading more users...',
                                              style: TextStyle(
                                                color: Colors.grey[600],
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        )
                                      : const SizedBox.shrink(), // Hide when not loading
                                ),
                              )
                            : _filteredProfiles.isNotEmpty
                                ? Container(
                                    margin: const EdgeInsets.all(16),
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.08),
                                          blurRadius: 20,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: Colors.green.withOpacity(0.1),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            Icons.check_circle_outline_rounded,
                                            color: Colors.green[600],
                                            size: 24,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'All Users Loaded',
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.grey[800],
                                              ),
                                            ),
                                            Text(
                                              'Showing all ${profileProvider.totalCount} users',
                                              style: TextStyle(
                                                color: Colors.grey[600],
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  )
                                : const SizedBox.shrink();
                      }

                      final profile = _filteredProfiles[index];
                      final isOwnProfile = currentUserId == profile.userId;
                      if (isOwnProfile) return const SizedBox.shrink(); // Use SizedBox.shrink for better performance
                      
                      final isComplete = profile.userId;
                      if (isComplete.isEmpty) return const SizedBox.shrink();

                      return _ProfileCard(
                        profile: profile,
                        onTap: () => _viewProfile(profile),
                        onConnect: () => _connectWithUser(profile),
                        theme: theme,
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Optimized profile card widget for better performance
class _ProfileCard extends StatelessWidget {
  final ArtistProfile profile;
  final VoidCallback onTap;
  final VoidCallback onConnect;
  final ThemeData theme;

  const _ProfileCard({
    required this.profile,
    required this.onTap,
    required this.onConnect,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E293B).withOpacity(0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(
          color: const Color(0xFFF1F5F9),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                // Enhanced profile image
                Hero(
                  tag: 'profile_${profile.userId}',
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: theme.primaryColor.withOpacity(0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                      border: Border.all(
                        color: Colors.white,
                        width: 4,
                      ),
                    ),
                    child: CircleAvatar(
                      radius: 45,
                      backgroundColor: const Color(0xFFF1F5F9),
                      backgroundImage: (profile.summary?.pictureUrl?.isNotEmpty ?? false)
                          ? NetworkImage(profile.summary!.pictureUrl!)
                          : null,
                      child: (profile.summary?.pictureUrl?.isEmpty ?? true)
                          ? Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    theme.primaryColor,
                                    theme.primaryColor.withOpacity(0.8),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  profile.firstName[0].toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 36,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    letterSpacing: -1,
                                  ),
                                ),
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                // Enhanced user info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${profile.firstName} ${profile.lastName}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                          letterSpacing: -0.5,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.location_on_outlined,
                              size: 16,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              profile.cityName?.isNotEmpty == true 
                                  ? profile.cityName!
                                  : 'Location not set',
                              style: const TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.2,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      if (profile.skills.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.star_outline_rounded,
                                size: 16,
                                color: Color(0xFFD97706),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                profile.skills.take(2).join(', '),
                                style: const TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: 0.2,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                // Enhanced action menu
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFE2E8F0),
                      width: 1,
                    ),
                  ),
                  child: PopupMenuButton<String>(
                    icon: Container(
                      padding: const EdgeInsets.all(10),
                      child: const Icon(
                        Icons.more_vert_rounded,
                        color: Color(0xFF64748B),
                        size: 22,
                      ),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 8,
                    onSelected: (value) {
                      switch (value) {
                        case 'view':
                          onTap();
                          break;
                        case 'chat':
                          onConnect();
                          break;
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem<String>(
                        value: 'view',
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: theme.primaryColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.visibility_rounded,
                                color: theme.primaryColor,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'View Profile',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem<String>(
                        value: 'chat',
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: theme.primaryColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.chat_bubble_outline_rounded,
                                color: theme.primaryColor,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'Start Chat',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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
