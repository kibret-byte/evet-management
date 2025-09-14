import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:final_event/models/artist_profile.dart';
import 'package:final_event/models/experience.dart';
import 'package:final_event/models/gallary.dart';
import 'package:final_event/models/user_role.dart';
import 'package:final_event/constants/app_constants.dart';
import 'package:flutter/foundation.dart';

class ArtistProfileService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Cache for valid user IDs to avoid repeated database calls
  Set<String>? _cachedValidUserIds;
  DateTime? _lastCacheTime;
  static const Duration _cacheValidity = Duration(minutes: 5);

  // Get collection reference
  CollectionReference get _profilesCollection =>
      _firestore.collection(AppConstants.artistProfilesCollection);

  // Get cached valid user IDs
  Future<Set<String>> _getValidUserIds() async {
    final now = DateTime.now();
    
    // Return cached data if still valid
    if (_cachedValidUserIds != null && 
        _lastCacheTime != null && 
        now.difference(_lastCacheTime!) < _cacheValidity) {
      return _cachedValidUserIds!;
    }

    // Fetch fresh data
    final usersSnapshot = await _firestore.collection('users').get();
    final validUserIds = usersSnapshot.docs
        .where((doc) {
          final roleStr = doc.data()['role'] as String?;
          if (roleStr == null) return false;
          final role = UserRoleExtension.fromString(roleStr);
          return role == UserRole.serviceProvider || role == UserRole.client;
        })
        .map((doc) => doc.id)
        .toSet();

    // Update cache
    _cachedValidUserIds = validUserIds;
    _lastCacheTime = now;

    if (kDebugMode) {
      debugPrint('Cached ${validUserIds.length} valid user IDs');
    }

    return validUserIds;
  }

  // Clear cache (call when user roles change)
  void clearCache() {
    _cachedValidUserIds = null;
    _lastCacheTime = null;
  }

  // Load profile by user ID with better error handling and caching
  Future<ArtistProfile?> loadProfile(String userId) async {
    try {
      final doc = await _firestore
          .collection(AppConstants.artistProfilesCollection)
          .doc(userId)
          .get(const GetOptions(
            source: Source.serverAndCache,
            serverTimestampBehavior: ServerTimestampBehavior.estimate,
          ));
      
      if (!doc.exists) return null;
      
      return ArtistProfile.fromMap(doc.data() as Map<String, dynamic>);
    } catch (e) {
      debugPrint('Error loading artist profile: $e');
      rethrow;
    }
  }

  // Optimized profile loading with cache-first strategy
  Future<ArtistProfile?> loadProfileOptimized(String userId) async {
    try {
      // First try to get from cache
      final doc = await _firestore
          .collection(AppConstants.artistProfilesCollection)
          .doc(userId)
          .get(const GetOptions(
            source: Source.cache,
          ));
      
      if (doc.exists) {
        return ArtistProfile.fromMap(doc.data() as Map<String, dynamic>);
      }
      
      // If not in cache, get from server
      final serverDoc = await _firestore
          .collection(AppConstants.artistProfilesCollection)
          .doc(userId)
          .get(const GetOptions(
            source: Source.server,
            serverTimestampBehavior: ServerTimestampBehavior.estimate,
          ));
      
      if (!serverDoc.exists) return null;
      
      return ArtistProfile.fromMap(serverDoc.data() as Map<String, dynamic>);
    } catch (e) {
      debugPrint('Error loading artist profile: $e');
      rethrow;
    }
  }

  Future<List<ArtistProfile>> getAllProfiles() async {
    try {
      final profileSnapshot = await _profilesCollection
          .orderBy('firstName')
          .get();

      final profiles = <ArtistProfile>[];

      for (var doc in profileSnapshot.docs) {
        final profileData = doc.data() as Map<String, dynamic>;

        // Skip if userId is null or empty
        if (profileData['userId'] == null || profileData['userId'].toString().isEmpty) {
          continue;
        }

        final profile = ArtistProfile.fromMap(profileData);

        // Fetch corresponding user document using userId
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(profile.userId)
            .get();

        if (userDoc.exists) {
          final userData = userDoc.data()!;

          // Skip only if explicitly inactive
          if (userData['isActive'] == false) {
            continue;
          }

          profiles.add(profile);
          debugPrint('Included Profile: ${profile.firstName} ${profile.lastName} | ID: ${profile.userId}');
        }
      }

      debugPrint('Retrieved ${profiles.length} artist profiles with active or undefined status');
      return profiles;
    } catch (e) {
      debugPrint('Error fetching artist profiles: $e');
      rethrow;
    }
  }


  // Future<List<ArtistProfile>> getAllProfiles() async {
  //   try {
  //     final snapshot = await _profilesCollection
  //         .orderBy('firstName')
  //         .get();
  //
  //     final profiles = snapshot.docs
  //         .map((doc) => ArtistProfile.fromMap(doc.data() as Map<String, dynamic>))
  //         .toList();
  //
  //     debugPrint('Retrieved ${profiles.length} artist profiles');
  //     for (var profile in profiles) {
  //       debugPrint('Profile: ${profile.firstName} ${profile.lastName} | ID: ${profile.userId}');
  //     }
  //
  //     return profiles;
  //   } catch (e) {
  //     debugPrint('Error fetching all artist profiles: $e');
  //     rethrow;
  //   }
  // }

  // Get profiles with pagination for better performance (only ServiceProvider and Client users)
  Future<List<ArtistProfile>> getProfilesPaginated({
    required int limit,
    DocumentSnapshot? lastDocument,
    String? searchQuery,
  }) async {
    try {
      // Get cached valid user IDs
      final validUserIds = await _getValidUserIds();

      if (kDebugMode) {
        debugPrint('Found ${validUserIds.length} valid users for pagination');
      }

      Query query = _profilesCollection;
      
      // Always order by a field for consistent pagination
      query = query.orderBy('firstName');
      
      // Apply pagination
      if (lastDocument != null) {
        query = query.startAfterDocument(lastDocument);
      }
      
      // Get more profiles to account for filtering, but not too many
      final fetchLimit = searchQuery != null && searchQuery.isNotEmpty 
          ? limit * 3  // More for search to ensure we get enough results
          : limit * 2;  // Less for normal pagination
      
      query = query.limit(fetchLimit);
      
      final snapshot = await query.get();
      
      if (kDebugMode) {
        debugPrint('Retrieved ${snapshot.docs.length} profiles from Firestore');
      }
      
      final allProfiles = snapshot.docs
          .map((doc) => ArtistProfile.fromMap(doc.data() as Map<String, dynamic>))
          .where((profile) => profile.userId.isNotEmpty && validUserIds.contains(profile.userId))
          .toList();

      if (kDebugMode) {
        debugPrint('After filtering, ${allProfiles.length} profiles remain');
      }

      // Apply search filter client-side if provided
      if (searchQuery != null && searchQuery.isNotEmpty) {
        final filteredProfiles = allProfiles.where((profile) {
          final name = '${profile.firstName} ${profile.lastName}'.toLowerCase();
          final email = profile.email.toLowerCase();
          final title = profile.summary?.title?.toLowerCase() ?? '';
          final query = searchQuery.toLowerCase();
          
          return name.contains(query) ||
                 email.contains(query) ||
                 title.contains(query);
        }).toList();
        
        if (kDebugMode) {
          debugPrint('Search filtered to ${filteredProfiles.length} profiles');
        }
        
        return filteredProfiles.take(limit).toList();
      }

      return allProfiles.take(limit).toList();
    } catch (e) {
      debugPrint('Error fetching paginated profiles: $e');
      rethrow;
    }
  }

  // Get profiles count for pagination info (only ServiceProvider and Client users)
  Future<int> getProfilesCount() async {
    try {
      // Get cached valid user IDs
      final validUserIds = await _getValidUserIds();

      if (kDebugMode) {
        debugPrint('Valid user IDs: $validUserIds');
      }

      // Count profiles that belong to valid users (ordered by firstName for consistency)
      final profilesSnapshot = await _profilesCollection.orderBy('firstName').get();
      final validProfiles = profilesSnapshot.docs
          .where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final profileUserId = data['userId'] as String?;
            return profileUserId != null && validUserIds.contains(profileUserId);
          })
          .length;

      if (kDebugMode) {
        debugPrint('Found ${validUserIds.length} valid users, ${validProfiles} valid profiles');
      }
      
      return validProfiles;
    } catch (e) {
      debugPrint('Error getting profiles count: $e');
      return 0;
    }
  }

  // Get pagination info including total count, current page, total pages
  Future<Map<String, dynamic>> getPaginationInfo({
    required int currentPage,
    required int pageSize,
    DocumentSnapshot? lastDocument,
  }) async {
    try {
      final totalCount = await getProfilesCount();
      final totalPages = (totalCount / pageSize).ceil();
      final hasNextPage = currentPage < totalPages;
      
      return {
        'totalCount': totalCount,
        'currentPage': currentPage,
        'totalPages': totalPages,
        'pageSize': pageSize,
        'hasNextPage': hasNextPage,
        'lastDocument': lastDocument,
      };
    } catch (e) {
      debugPrint('Error getting pagination info: $e');
      return {
        'totalCount': 0,
        'currentPage': currentPage,
        'totalPages': 0,
        'pageSize': pageSize,
        'hasNextPage': false,
        'lastDocument': lastDocument,
      };
    }
  }

  // Search profiles with pagination (only ServiceProvider and Client users)
  Future<List<ArtistProfile>> searchProfiles({
    required String query,
    required int limit,
    DocumentSnapshot? lastDocument,
  }) async {
    try {
      // Get cached valid user IDs
      final validUserIds = await _getValidUserIds();

      // Get all profiles ordered by firstName and filter by valid users
      final allProfiles = await getAllProfiles();
      final validProfiles = allProfiles.where((profile) => profile.userId.isNotEmpty && validUserIds.contains(profile.userId)).toList();
      
      final filteredProfiles = validProfiles.where((profile) {
        final name = '${profile.firstName} ${profile.lastName}'.toLowerCase();
        final email = profile.email.toLowerCase();
        final title = profile.summary?.title?.toLowerCase() ?? '';
        final queryLower = query.toLowerCase();
        
        return name.contains(queryLower) ||
               email.contains(queryLower) ||
               title.contains(queryLower);
      }).toList();
      
      if (kDebugMode) {
        debugPrint('Found ${validProfiles.length} valid profiles, ${filteredProfiles.length} matching search');
      }
      
      return filteredProfiles.take(limit).toList();
    } catch (e) {
      debugPrint('Error searching profiles: $e');
      rethrow;
    }
  }

  // Get last document for pagination
  Future<DocumentSnapshot?> getLastDocument(String userId) async {
    try {
      final doc = await _profilesCollection.doc(userId).get();
      return doc;
    } catch (e) {
      debugPrint('Error getting last document: $e');
      return null;
    }
  }

  // Save profile data
  Future<void> saveProfile(String userId, Map<String, dynamic> profileData) async {
    try {
      // Extract data from the different sections
      final detailsData = profileData['details'] ?? {};
      final summaryData = profileData['summary'] ?? {};
      final skills = profileData['skills'] ?? [];
      final experiences = profileData['experiences'] ?? [];
      final galleryData = profileData['gallery'] ?? {};

      // Prepare the complete profile data
      final completeProfileData = {
        'userId': userId,
        'firstName': detailsData['firstName'] ?? '',
        'lastName': detailsData['lastName'] ?? '',
        'email': detailsData['email'] ?? '',
        'phoneNumber': detailsData['phoneNumber'] ?? '',
        'birthDate': detailsData['birthDate'] != null
            ? Timestamp.fromDate(detailsData['birthDate'])
            : null,
        'address1': detailsData['address1'] ?? '',
        'address2': detailsData['address2'] ?? '',
        'cityName': detailsData['cityName'] ?? '',
        'region': detailsData['region'] ?? '',
        'state': detailsData['state'] ?? '',
        'zipCode': detailsData['zipCode'] ?? '',
        'summary': summaryData.isNotEmpty
            ? {
                'title': summaryData['title'] ?? '',
                'description': summaryData['description'] ?? '',
                'pictureUrl': summaryData['pictureUrl'] ?? '',
                'videoUrl': summaryData['videoUrl'] ?? '',
              }
            : null,
        'skills': skills,
        'experiences': experiences,
        'gallary': {
          'pictureUrls': galleryData['pictureUrls'] ?? [],
          'videoUrls': galleryData['videoUrls'] ?? [],
        },
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Save to Firestore
      await _profilesCollection.doc(userId).set(
        completeProfileData,
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint('Error saving artist profile: $e');
      rethrow;
    }
  }

  // Get profile stream for real-time updates
  Stream<ArtistProfile?> getProfileStream(String userId) {
    return _profilesCollection.doc(userId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return ArtistProfile.fromMap(doc.data() as Map<String, dynamic>);
    });
  }

  // Update specific profile fields
  Future<void> updateProfileFields(String userId, Map<String, dynamic> fields) async {
    try {
      await _profilesCollection.doc(userId).update({
        ...fields,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error updating profile fields: $e');
      rethrow;
    }
  }

  // Add a new experience
  Future<void> addExperience(String userId, Experience experience) async {
    try {
      final profile = await loadProfile(userId);
      if (profile == null) {
        throw Exception('Profile not found');
      }

      final experiences = [...profile.experiences, experience];
      await updateProfileFields(userId, {
        'experiences': experiences.map((e) => e.toMap()).toList(),
      });
    } catch (e) {
      debugPrint('Error adding experience: $e');
      rethrow;
    }
  }

  // Update an experience
  Future<void> updateExperience(
    String userId,
    String experienceId,
    Experience updatedExperience,
  ) async {
    try {
      final profile = await loadProfile(userId);
      if (profile == null) {
        throw Exception('Profile not found');
      }

      final experiences = profile.experiences.map((e) {
        if (e.id == experienceId) {
          return updatedExperience;
        }
        return e;
      }).toList();

      await updateProfileFields(userId, {
        'experiences': experiences.map((e) => e.toMap()).toList(),
      });
    } catch (e) {
      debugPrint('Error updating experience: $e');
      rethrow;
    }
  }

  // Delete an experience
  Future<void> deleteExperience(String userId, String experienceId) async {
    try {
      final profile = await loadProfile(userId);
      if (profile == null) {
        throw Exception('Profile not found');
      }

      final experiences = profile.experiences.where((e) => e.id != experienceId).toList();
      await updateProfileFields(userId, {
        'experiences': experiences.map((e) => e.toMap()).toList(),
      });
    } catch (e) {
      debugPrint('Error deleting experience: $e');
      rethrow;
    }
  }

  // Add gallery items
  Future<void> addGalleryItems({
    required String userId,
    List<String>? pictureUrls,
    List<String>? videoUrls,
  }) async {
    try {
      final profile = await loadProfile(userId);
      if (profile == null) {
        throw Exception('Profile not found');
      }

      final updatedGallery = {
        'pictureUrls': [
          ...profile.gallary.pictureUrls ?? [],
          ...pictureUrls ?? [],
        ],
        'videoUrls': [
          ...profile.gallary.videoUrls ?? [],
          ...videoUrls ?? [],
        ],
      };

      await updateProfileFields(userId, {'gallary': updatedGallery});
    } catch (e) {
      debugPrint('Error adding gallery items: $e');
      rethrow;
    }
  }

  // Remove gallery item
  Future<void> removeGalleryItem({
    required String userId,
    String? pictureUrl,
    String? videoUrl,
  }) async {
    try {
      final profile = await loadProfile(userId);
      if (profile == null) {
        throw Exception('Profile not found');
      }

      final updatedGallery = {
        'pictureUrls': pictureUrl != null
            ? (profile.gallary.pictureUrls ?? [])
                .where((url) => url != pictureUrl)
                .toList()
            : profile.gallary.pictureUrls,
        'videoUrls': videoUrl != null
            ? (profile.gallary.videoUrls ?? [])
                .where((url) => url != videoUrl)
                .toList()
            : profile.gallary.videoUrls,
      };

      await updateProfileFields(userId, {'gallary': updatedGallery});
    } catch (e) {
      debugPrint('Error removing gallery item: $e');
      rethrow;
    }
  }

  // Debug method to check what roles are in the database
  Future<void> debugUserRoles() async {
    try {
      final usersSnapshot = await _firestore.collection('users').get();
      debugPrint('=== DEBUG USER ROLES ===');
      for (final doc in usersSnapshot.docs) {
        final data = doc.data();
        final roleStr = data['role'] as String?;
        final firstName = data['firstName'] as String?;
        final lastName = data['lastName'] as String?;
        
        // Convert to enum for better debugging
        final role = UserRoleExtension.fromString(roleStr);
        
        debugPrint('User ${doc.id}: ${firstName} ${lastName} - Role String: $roleStr, Role Enum: $role');
      }
      debugPrint('=== END DEBUG USER ROLES ===');
    } catch (e) {
      debugPrint('Error debugging user roles: $e');
    }
  }
}
