import 'package:flutter/foundation.dart';
import 'package:final_event/models/organizer.dart';
import 'package:final_event/models/artist.dart';
import 'package:final_event/services/organizer_service.dart';

class OrganizerProvider with ChangeNotifier {
  final OrganizerService _organizerService = OrganizerService();

  Organizer? _organizer;
  List<Artist> _artists = [];
  List<Artist> _filteredArtists = [];
  Map<String, int> _stats = {};
  bool _isLoading = false;
  String _searchQuery = '';
  String? _selectedSkill;

  // Getters
  Organizer? get organizer => _organizer;
  List<Artist> get artists => _filteredArtists.isEmpty && _searchQuery.isEmpty && _selectedSkill == null
      ? _artists
      : _filteredArtists;
  Map<String, int> get stats => _stats;
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  String? get selectedSkill => _selectedSkill;

  // Load organizer profile
  Future<void> loadOrganizerProfile(String userId) async {
    _isLoading = true;
    notifyListeners();

    try {
      _organizer = await _organizerService.getOrganizerProfile(userId);
      if (_organizer != null) {
        await loadStats(userId);
      }
    } catch (e) {
      debugPrint('Error loading organizer profile: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Update organizer profile
  Future<void> updateProfile({
    required String userId,
    required String firstName,
    required String lastName,
    String? phoneNumber,
    String? bio,
    String? website,
    String? company,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final data = {
        'firstName': firstName,
        'lastName': lastName,
        'phoneNumber': phoneNumber,
        'bio': bio,
        'website': website,
        'company': company,
      };

      await _organizerService.updateOrganizerProfile(userId, data);

      if (_organizer != null) {
        _organizer = _organizer!.copyWith(
          firstName: firstName,
          lastName: lastName,
          phoneNumber: phoneNumber,
          bio: bio,
          website: website,
          company: company,
        );
      }
    } catch (e) {
      debugPrint('Error updating profile: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Load artists
  void loadArtists() {
    _organizerService.getArtists().listen((artists) {
      _artists = artists;
      _applyFilters();
      notifyListeners();
    });
  }

  // Search artists
  void searchArtists(String query) {
    _searchQuery = query;
    if (query.isEmpty) {
      _filteredArtists = [];
    } else {
      _organizerService.searchArtists(query).listen((artists) {
        _filteredArtists = artists;
        notifyListeners();
      });
    }
    notifyListeners();
  }

  // Filter by skill
  void filterBySkill(String? skill) {
    _selectedSkill = skill;
    _applyFilters();
    notifyListeners();
  }

  // Apply filters
  void _applyFilters() {
    if (_selectedSkill != null) {
      _organizerService.getArtistsBySkill(_selectedSkill!).listen((artists) {
        _filteredArtists = artists;
        notifyListeners();
      });
    } else if (_searchQuery.isEmpty) {
      _filteredArtists = [];
    }
  }

  // Clear filters
  void clearFilters() {
    _searchQuery = '';
    _selectedSkill = null;
    _filteredArtists = [];
    notifyListeners();
  }

  // Load statistics
  Future<void> loadStats(String organizerId) async {
    try {
      _stats = await _organizerService.getOrganizerStats(organizerId);
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading stats: $e');
      rethrow;
    }
  }

  // Update event counts
  Future<void> updateEventCounts(String organizerId) async {
    try {
      await _organizerService.updateEventCounts(organizerId);
      await loadStats(organizerId);
    } catch (e) {
      debugPrint('Error updating event counts: $e');
      rethrow;
    }
  }

  // Clear data
  void clear() {
    _organizer = null;
    _artists = [];
    _filteredArtists = [];
    _stats = {};
    _searchQuery = '';
    _selectedSkill = null;
    notifyListeners();
  }
}
// TODO Implement this library.

