import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../constants/app_constants.dart';
import '../models/broadcast_summary.dart';

class BroadcastService {
  final _db = FirebaseFirestore.instance;

  Future<List<BroadcastSummary>> fetchBroadcastsForUser(String userId) async {
    try {
      debugPrint('🔍 Fetching broadcasts for user: $userId');
      
      // Try the optimized query first
      final snapshot = await _db
          .collection(AppConstants.chatsCollection)
          .where('participants', arrayContains: userId)
          .where('type', isEqualTo: 'ChatType.broadcast')
          .orderBy('createdAt', descending: true)
          .get();

      final broadcasts = snapshot.docs.map((doc) => BroadcastSummary.fromFirestore(doc)).toList();
      debugPrint('✅ Found ${broadcasts.length} broadcasts');
      return broadcasts;
      
    } catch (e) {
      debugPrint('❌ Error with optimized query: $e');
      
      // Fallback to simpler query if index doesn't exist
      if (e.toString().contains('FAILED_PRECONDITION') || 
          e.toString().contains('requires an index')) {
        debugPrint('🔄 Falling back to simpler query');
        
        try {
          final fallbackSnapshot = await _db
              .collection(AppConstants.chatsCollection)
              .where('participants', arrayContains: userId)
              .get();

          final allChats = fallbackSnapshot.docs.map((doc) => BroadcastSummary.fromFirestore(doc)).toList();
          
          // Filter broadcasts in memory
          final broadcasts = allChats.where((chat) => 
            chat.type.toString().contains('broadcast')
          ).toList();
          
          // Sort by creation date
          broadcasts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          
          debugPrint('✅ Found ${broadcasts.length} broadcasts with fallback query');
          return broadcasts;
          
        } catch (fallbackError) {
          debugPrint('❌ Fallback query also failed: $fallbackError');
          throw Exception('Unable to fetch broadcasts. Please try again later.');
        }
      }
      
      // Re-throw other errors
      throw Exception('Failed to fetch broadcasts: $e');
    }
  }

  Future<void> deleteBroadcast(String broadcastId) async {
    try {
      debugPrint('🗑️ Deleting broadcast: $broadcastId');
      
      await _db.collection(AppConstants.chatsCollection).doc(broadcastId).delete();
      
      debugPrint('✅ Broadcast deleted successfully');
    } catch (e) {
      debugPrint('❌ Error deleting broadcast: $e');
      throw Exception('Failed to delete broadcast: $e');
    }
  }

  /// Create a new broadcast
  Future<String> createBroadcast({
    required String senderId,
    required String content,
    required List<String> recipientIds,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      debugPrint('📢 Creating broadcast from $senderId to ${recipientIds.length} recipients');
      
      final broadcastData = {
        'senderId': senderId,
        'content': content,
        'recipientIds': recipientIds,
        'type': 'ChatType.broadcast',
        'createdAt': FieldValue.serverTimestamp(),
        'metadata': metadata ?? {},
      };

      final docRef = await _db.collection(AppConstants.chatsCollection).add(broadcastData);
      
      debugPrint('✅ Broadcast created with ID: ${docRef.id}');
      return docRef.id;
      
    } catch (e) {
      debugPrint('❌ Error creating broadcast: $e');
      throw Exception('Failed to create broadcast: $e');
    }
  }

  /// Get broadcast statistics
  Future<Map<String, dynamic>> getBroadcastStats() async {
    try {
      final snapshot = await _db
          .collection(AppConstants.chatsCollection)
          .where('type', isEqualTo: 'ChatType.broadcast')
          .get();

      final totalBroadcasts = snapshot.docs.length;
      int totalRecipients = 0;
      
      for (final doc in snapshot.docs) {
        final recipientIds = List<String>.from(doc.data()['recipientIds'] ?? []);
        totalRecipients += recipientIds.length;
      }

      return {
        'totalBroadcasts': totalBroadcasts,
        'totalRecipients': totalRecipients,
        'averageRecipients': totalBroadcasts > 0 ? totalRecipients / totalBroadcasts : 0,
      };
      
    } catch (e) {
      debugPrint('❌ Error getting broadcast stats: $e');
      return {
        'totalBroadcasts': 0,
        'totalRecipients': 0,
        'averageRecipients': 0,
      };
    }
  }
}
