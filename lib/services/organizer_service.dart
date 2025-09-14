import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:final_event/models/organizer.dart';
import 'package:final_event/models/artist.dart';
import 'package:flutter/foundation.dart';

class OrganizerService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get organizer profile from users collection
  Future<Organizer?> getOrganizerProfile(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (doc.exists) {
        return Organizer.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      debugPrint('Error getting organizer profile: $e');
      rethrow;
    }
  }

  // Update organizer profile in both collections
  Future<void> updateOrganizerProfile(String userId, Map<String, dynamic> data) async {
    try {
      final batch = _firestore.batch();

      // Update users collection
      final userRef = _firestore.collection('users').doc(userId);
      batch.update(userRef, {
        ...data,
        'displayName': '${data['firstName']} ${data['lastName']}'.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Update artist_profiles collection (if exists)
      final profileRef = _firestore.collection('artist_profiles').doc(userId);
      final profileDoc = await profileRef.get();

      if (profileDoc.exists) {
        batch.update(profileRef, {
          'firstName': data['firstName'],
          'lastName': data['lastName'],
          'phoneNumber': data['phoneNumber'],
          'displayName': '${data['firstName']} ${data['lastName']}'.trim(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();
    } catch (e) {
      debugPrint('Error updating organizer profile: $e');
      rethrow;
    }
  }

  // Get all artists
  Stream<List<Artist>> getArtists() {
    return _firestore
        .collection('users')
        .where('role', isEqualTo: 'artist')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => Artist.fromFirestore(doc)).toList();
    });
  }

  // Search artists by name or skills
  Stream<List<Artist>> searchArtists(String query) {
    if (query.isEmpty) {
      return getArtists();
    }

    return _firestore
        .collection('users')
        .where('role', isEqualTo: 'artist')
        .snapshots()
        .map((snapshot) {
      final artists = snapshot.docs.map((doc) => Artist.fromFirestore(doc)).toList();

      return artists.where((artist) {
        final name = '${artist.firstName} ${artist.lastName}'.toLowerCase();
        final skills = artist.skills.join(' ').toLowerCase();
        final searchQuery = query.toLowerCase();

        return name.contains(searchQuery) || skills.contains(searchQuery);
      }).toList();
    });
  }

  // Filter artists by skill
  Stream<List<Artist>> getArtistsBySkill(String skill) {
    return _firestore
        .collection('users')
        .where('role', isEqualTo: 'artist')
        .where('skills', arrayContains: skill)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => Artist.fromFirestore(doc)).toList();
    });
  }

  // Get organizer statistics
  Future<Map<String, int>> getOrganizerStats(String organizerId) async {
    try {
      final eventsSnapshot = await _firestore
          .collection('events')
          .where('organizerId', isEqualTo: organizerId)
          .get();

      final events = eventsSnapshot.docs;
      final now = DateTime.now();

      int totalEvents = events.length;
      int publishedEvents = 0;
      int upcomingEvents = 0;
      int completedEvents = 0;
      int totalLikes = 0;

      for (final doc in events) {
        final data = doc.data();
        final status = data['status'] ?? '';
        final startDate = (data['startDate'] as Timestamp?)?.toDate();
        final endDate = (data['endDate'] as Timestamp?)?.toDate();
        final likes = data['likeCount'] ?? 0;

        totalLikes += likes as int;

        if (status == 'published') publishedEvents++;
        if (startDate != null && startDate.isAfter(now)) upcomingEvents++;
        if (endDate != null && endDate.isBefore(now)) completedEvents++;
      }

      return {
        'totalEvents': totalEvents,
        'publishedEvents': publishedEvents,
        'upcomingEvents': upcomingEvents,
        'completedEvents': completedEvents,
        'totalLikes': totalLikes,
      };
    } catch (e) {
      debugPrint('Error getting organizer stats: $e');
      rethrow;
    }
  }

  // Update organizer event counts
  Future<void> updateEventCounts(String organizerId) async {
    try {
      final stats = await getOrganizerStats(organizerId);
      await _firestore.collection('users').doc(organizerId).update({
        'totalEvents': stats['totalEvents'],
        'activeEvents': stats['upcomingEvents'],
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error updating event counts: $e');
      rethrow;
    }
  }
}
