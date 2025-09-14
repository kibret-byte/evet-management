import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:final_event/models/artist_profile.dart';
import 'package:final_event/models/subscription.dart';
import 'package:final_event/services/artist_profile_service.dart';

class ProfileProvider extends ChangeNotifier {
  // Core data
  ArtistProfile? _currentUserProfile;
  bool _isLoading = false;
  bool _hasSubscription = false;
  String? _lastLoadedUserId;
  DateTime? _lastLoadTime;
  static const Duration _cacheValidity = Duration(minutes: 5);

  // Getters
  ArtistProfile? get currentUserProfile => _currentUserProfile;
  ArtistProfile? _selectedProfile;
  String? _error;
  ArtistProfile? get selectedProfile => _selectedProfile;
  String? get error => _error;
  bool get hasSubscription => _hasSubscription;
  bool get isLoading => _isLoading;

  final ArtistProfileService _profileService = ArtistProfileService();
  List<ArtistProfile> _allProfiles = [];
  List<ArtistProfile> get allProfiles => _allProfiles;

  // Pagination support
  List<ArtistProfile> _paginatedProfiles = [];
  bool _hasMoreProfiles = true;
  DocumentSnapshot? _lastDocument;
  static const int _pageSize = 20;
  bool _isLoadingMore = false;

  // Pagination info
  int _totalCount = 0;
  int _currentPage = 0;
  int _totalPages = 0;
  bool _hasNextPage = false;

  List<ArtistProfile> get paginatedProfiles => _paginatedProfiles;
  bool get hasMoreProfiles => _hasMoreProfiles;
  bool get isLoadingMore => _isLoadingMore;
  
  // Pagination info getters
  int get totalCount => _totalCount;
  int get currentPage => _currentPage;
  int get totalPages => _totalPages;
  bool get hasNextPage => _hasNextPage;
  int get pageSize => _pageSize;

  // Check if cached data is still valid
  bool _isCacheValid(String userId) {
    if (_lastLoadedUserId != userId || _lastLoadTime == null) {
      return false;
    }
    return DateTime.now().difference(_lastLoadTime!) < _cacheValidity;
  }

  // Load current user profile with caching
  Future<void> loadCurrentUserProfile(String userId) async {
    // Check if we have valid cached data
    if (_isCacheValid(userId) && _currentUserProfile != null) {
      return; // Use cached data
    }

    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      _currentUserProfile = await _profileService.loadProfile(userId);
      _lastLoadedUserId = userId;
      _lastLoadTime = DateTime.now();
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      rethrow; // Re-throw to handle in UI
    }
  }

  // Load profile without blocking UI
  Future<void> loadCurrentUserProfileSilently(String userId) async {
    // Check if we have valid cached data
    if (_isCacheValid(userId) && _currentUserProfile != null) {
      return; // Use cached data
    }

    try {
      _currentUserProfile = await _profileService.loadProfile(userId);
      _lastLoadedUserId = userId;
      _lastLoadTime = DateTime.now();
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  // Clear cache
  void clearCache() {
    _lastLoadedUserId = null;
    _lastLoadTime = null;
  }

  // Force refresh (ignores cache)
  Future<void> refreshProfile(String userId) async {
    clearCache();
    await loadCurrentUserProfile(userId);
  }

  // Load another user's profile
  Future<void> loadSelectedProfile(String userId) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();
      
      _selectedProfile = await _profileService.loadProfile(userId);
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
    }
  }

  // Pre-load selected profile without blocking UI
  Future<void> preloadSelectedProfile(String userId) async {
    try {
      _selectedProfile = await _profileService.loadProfileOptimized(userId);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Clear selected profile
  void clearSelectedProfile() {
    _selectedProfile = null;
    notifyListeners();
  }

  Future<void> loadAllProfiles() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      _allProfiles = await _profileService.getAllProfiles();

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
    }
  }

  // Load profiles with pagination for better performance
  Future<void> loadProfilesPaginated({String? searchQuery}) async {
    try {
      _isLoading = true;
      _error = null;
      // Defer notifyListeners to avoid calling during build
      Future.microtask(() => notifyListeners());

      if (kDebugMode) {
        debugPrint('Loading initial profiles. Search query: $searchQuery');
      }

      final profiles = await _profileService.getProfilesPaginated(
        limit: _pageSize,
        lastDocument: _lastDocument,
        searchQuery: searchQuery,
      );

      if (kDebugMode) {
        debugPrint('Received ${profiles.length} initial profiles');
      }

      if (searchQuery != null && searchQuery.isNotEmpty) {
        // For search, replace the list
        _paginatedProfiles = profiles;
        _hasMoreProfiles = profiles.length == _pageSize;
      } else {
        // For initial load, replace the list (not append)
        _paginatedProfiles = profiles;
        _hasMoreProfiles = profiles.length == _pageSize;
      }

      if (profiles.isNotEmpty) {
        _lastDocument = await _profileService.getLastDocument(profiles.last.userId);
        if (kDebugMode) {
          debugPrint('Set last document: ${_lastDocument?.id}');
        }
      }

      // Update pagination info only for initial load
      if (_lastDocument == null) {
        await _updatePaginationInfo(1); // Start with page 1
      }

      if (kDebugMode) {
        debugPrint('Initial load complete. Total profiles: ${_paginatedProfiles.length}, Has more: $_hasMoreProfiles');
        debugPrint('Pagination: Page $_currentPage of $_totalPages (Total: $_totalCount)');
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      debugPrint('Error loading initial profiles: $e');
      notifyListeners();
    }
  }

  // Load more profiles (for infinite scroll)
  Future<void> loadMoreProfiles({String? searchQuery}) async {
    if (_isLoadingMore || !_hasMoreProfiles) {
      if (kDebugMode) {
        debugPrint('Provider: Skipping load more - isLoadingMore: $_isLoadingMore, hasMore: $_hasMoreProfiles');
      }
      return;
    }

    try {
      _isLoadingMore = true;
      notifyListeners();

      final currentCount = _paginatedProfiles.length;
      if (kDebugMode) {
        debugPrint('Provider: Loading more profiles. Current count: $currentCount, Last document: ${_lastDocument?.id}');
      }

      final profiles = await _profileService.getProfilesPaginated(
        limit: _pageSize,
        lastDocument: _lastDocument,
        searchQuery: searchQuery,
      );

      if (kDebugMode) {
        debugPrint('Provider: Received ${profiles.length} new profiles');
      }

      if (profiles.isNotEmpty) {
        // Check for duplicates before adding
        final existingIds = _paginatedProfiles.map((p) => p.userId).toSet();
        final newIds = profiles.map((p) => p.userId).toSet();
        final duplicates = existingIds.intersection(newIds);
        
        if (duplicates.isNotEmpty && kDebugMode) {
          debugPrint('Provider: WARNING - Duplicate profiles detected! Duplicates: $duplicates');
        }
        
        _paginatedProfiles.addAll(profiles);
        _hasMoreProfiles = profiles.length == _pageSize;
        _lastDocument = await _profileService.getLastDocument(profiles.last.userId);
        
        // Update pagination info for next page (only when not searching)
        if (searchQuery == null || searchQuery.isEmpty) {
          await _updatePaginationInfo(_currentPage + 1);
        }
        
        if (kDebugMode) {
          debugPrint('Provider: Updated total count: ${_paginatedProfiles.length}, Has more: $_hasMoreProfiles');
          debugPrint('Provider: Pagination: Page $_currentPage of $_totalPages (Total: $_totalCount)');
        }
      } else {
        _hasMoreProfiles = false;
        if (kDebugMode) {
          debugPrint('Provider: No more profiles available');
        }
      }

      _isLoadingMore = false;
      notifyListeners();
    } catch (e) {
      _isLoadingMore = false;
      _error = e.toString();
      debugPrint('Provider: Error loading more profiles: $e');
      notifyListeners();
    }
  }

  // Update pagination information
  Future<void> _updatePaginationInfo(int page) async {
    try {
      final paginationInfo = await _profileService.getPaginationInfo(
        currentPage: page,
        pageSize: _pageSize,
        lastDocument: _lastDocument,
      );

      _totalCount = paginationInfo['totalCount'] ?? 0;
      _currentPage = paginationInfo['currentPage'] ?? page;
      _totalPages = paginationInfo['totalPages'] ?? 0;
      _hasNextPage = paginationInfo['hasNextPage'] ?? false;

      debugPrint('Updated pagination info: Page $_currentPage of $_totalPages (Total: $_totalCount)');
    } catch (e) {
      debugPrint('Error updating pagination info: $e');
    }
  }

  // Reset pagination state
  void resetPagination() {
    _paginatedProfiles.clear();
    _hasMoreProfiles = true;
    _lastDocument = null;
    _isLoadingMore = false;
    
    // Reset pagination info
    _totalCount = 0;
    _currentPage = 0;
    _totalPages = 0;
    _hasNextPage = false;
    
    // Clear service cache to ensure fresh data
    _profileService.clearCache();
    
    if (kDebugMode) {
      debugPrint('Reset pagination state and cleared cache');
    }
  }

  // Search profiles with pagination
  Future<void> searchProfiles(String query) async {
    if (query.isEmpty) {
      resetPagination();
      // Defer the call to avoid setState during build
      Future.microtask(() => loadProfilesPaginated());
      return;
    }

    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final profiles = await _profileService.searchProfiles(
        query: query,
        limit: _pageSize,
        lastDocument: _lastDocument,
      );

      if (_lastDocument == null) {
        _paginatedProfiles = profiles;
      } else {
        _paginatedProfiles.addAll(profiles);
      }

      _hasMoreProfiles = profiles.length == _pageSize;

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
    }
  }

  // Update user profile
  Future<void> updateProfile(String userId, Map<String, dynamic> profileData) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();
      
      // Save profile data
      await _profileService.saveProfile(userId, profileData);
      
      // Clear cache and reload profile
      clearCache();
      _currentUserProfile = await _profileService.loadProfile(userId);
      _lastLoadedUserId = userId;
      _lastLoadTime = DateTime.now();
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
    }
  }

  // Set subscription status
  void setSubscriptionStatus(bool hasSubscription) {
    _hasSubscription = hasSubscription;
    notifyListeners();
  }

  // Check if user can view full profile details
  bool canViewFullProfile() {
    return _hasSubscription;
  }
}
