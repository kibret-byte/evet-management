import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:final_event/models/chat.dart';
import 'package:final_event/constants/app_constants.dart';
import 'package:final_event/services/firebase/firebase_core_service.dart';
import 'package:final_event/services/content_moderation_service.dart';
import 'package:final_event/services/chat_notification_service.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

class ChatService {
  final FirebaseCoreService _coreService;
  final ChatNotificationService _notificationService = ChatNotificationService();
  
  // Singleton pattern
  static final ChatService _instance = ChatService._internal();
  factory ChatService() => _instance;
  
  ChatService._internal() : _coreService = FirebaseCoreService();

  // Collection references
  CollectionReference get _chatsCollection {
    if (!_coreService.isInitialized) {
      throw FirebaseException(
        plugin: 'firebase_core',
        message: 'Firebase not initialized. Call initialize() first.',
      );
    }
    return _coreService.firestore.collection(AppConstants.chatsCollection);
  }

  Future<Chat> createGroup({
    required String name,
    required ChatType type,
    required List<String> participants,
    required String createdBy,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      if (!_coreService.isInitialized) {
        await _coreService.initialize();
      }

      // Prepare the chat document with required fields
      final chatData = {
        'name': name,
        'type': type.toString(),
        'participants': participants,
        'createdBy': createdBy,
        'createdAt': FieldValue.serverTimestamp(),
        'lastMessageTime': null,
        'metadata': metadata,
      };

      // Use a transaction to create the chat and participant records
      return await _coreService.firestore.runTransaction<Chat>(
        (transaction) async {
          // Create the chat document
          final chatRef = _chatsCollection.doc();
          transaction.set(chatRef, chatData);

          // Create participant documents
          for (final userId in participants) {
            final participantRef = chatRef.collection(AppConstants.participantsCollection).doc(userId);
            transaction.set(participantRef, {
              'role': userId == createdBy ? 'admin' : 'member',
              'joinedAt': FieldValue.serverTimestamp(),
            });
          }

          // Return the created chat with a placeholder createdAt
          return Chat.fromMap(chatRef.id, {
            ...chatData,
            'id': chatRef.id,
            'createdAt': Timestamp.fromDate(DateTime.now()), // Local fallback time
          });
        },
      );
    } catch (e) {
      debugPrint('Error creating chat: $e');
      rethrow;
    }
  }

  // Creates a new chat
  Future<Chat> createChat({
    required String name,
    required ChatType type,
    required List<String> participants,
    required String createdBy,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      // Create the chat document
      final chatData = {
        'name': name,
        'type': type.toString(),
        'participants': participants,
        'createdBy': createdBy,
        'createdAt': FieldValue.serverTimestamp(),
        'metadata': metadata,
      };
      
      // Use a transaction to create the chat and participant records
      return await _coreService.firestore.runTransaction<Chat>(
        (transaction) async {
          // Create the chat
          final chatRef = _chatsCollection.doc();
          transaction.set(chatRef, chatData);
          
          // Create participant records
          for (final userId in participants) {
            final participantRef = chatRef.collection(AppConstants.participantsCollection).doc(userId);
            transaction.set(participantRef, {
              'role': userId == createdBy ? 'admin' : 'member',
              'joinedAt': FieldValue.serverTimestamp(),
            });
          }
          
          // Return the chat with the generated ID
          return Chat.fromMap(chatRef.id, {
            ...chatData,
            'id': chatRef.id,
            'createdAt':  Timestamp.fromDate(DateTime.now())
          , // Use current time as placeholder
          });
        },
      );
    } catch (e) {
      debugPrint('Error creating chat: $e');
      rethrow;
    }
  }

  // Gets user's chats
  Stream<List<Chat>> getUserChats(String userId) {
    try {
      debugPrint('🔍 Getting chats for user: $userId');
      
      return _chatsCollection
          .where('participants', arrayContains: userId)
          .orderBy('lastMessageTime', descending: true)
          .snapshots()
          .handleError((error) {
            debugPrint('❌ Error in getUserChats: $error');
            // If there's an index error, fall back to a simpler query
            if (error.toString().contains('FAILED_PRECONDITION') || 
                error.toString().contains('requires an index')) {
              debugPrint('🔄 Index error detected, falling back to simpler query');
              return _chatsCollection
                  .where('participants', arrayContains: userId)
                  .snapshots();
            }
            // Rethrow other errors
            throw error;
          })
          .map((snapshot) {
            final chats = snapshot.docs.map((doc) => Chat.fromFirestore(doc)).toList();
            // If we're using the fallback query, sort in memory
            if (!snapshot.metadata.isFromCache) {
              chats.sort((a, b) {
                if (a.lastMessageTime == null) return 1;
                if (b.lastMessageTime == null) return -1;
                return b.lastMessageTime!.compareTo(a.lastMessageTime!);
              });
            }
            debugPrint('✅ Found ${chats.length} chats for user');
            return chats;
          });
    } catch (e) {
      debugPrint('❌ Exception in getUserChats: $e');
      // Return an empty stream in case of errors
      return Stream.value([]);
    }
  }

  // Gets chat messages
  Stream<List<Message>> getChatMessages(String chatId) {
    return _chatsCollection
        .doc(chatId)
        .collection(AppConstants.messagesCollection)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) => Message.fromFirestore(doc)).toList();
        });
  }

  // // Sends a message
  // Future<Message> sendMessage({
  //   required String chatId,
  //   required String senderId,
  //   required String content,
  //   required MessageType type,
  //   Map<String, dynamic>? metadata,
  // }) async {
  //   try {
  //     // Use a transaction to send the message and update the chat
  //     return await _coreService.firestore.runTransaction<Message>(
  //       (transaction) async {
  //         // Create the message
  //         final messageRef = _chatsCollection
  //             .doc(chatId)
  //             .collection(AppConstants.messagesCollection)
  //             .doc();
  //
  //         final messageData = {
  //           'chatId': chatId,
  //           'senderId': senderId,
  //           'content': content,
  //           'type': type.toString(),
  //           'timestamp': FieldValue.serverTimestamp(),
  //           'metadata': metadata,
  //           'readBy': [senderId],
  //         };
  //
  //         transaction.set(messageRef, messageData);
  //
  //         // Update the chat's last message
  //         final chatRef = _chatsCollection.doc(chatId);
  //         transaction.update(chatRef, {
  //           'lastMessage': content,
  //           'lastMessageTime': FieldValue.serverTimestamp(),
  //         });
  //
  //         // Return the message with the generated ID
  //         return Message.fromMap(messageRef.id, {
  //           ...messageData,
  //           'id': messageRef.id,
  //           'timestamp': Timestamp.fromDate(DateTime.now()),
  //
  //         });
  //       },
  //     );
  //   } catch (e) {
  //     debugPrint('Error sending message: $e');
  //     rethrow;
  //   }
  // }

  Future<Message> sendMessage({
    required String chatId,
    required String senderId,
    required String content,
    required MessageType type,
    Map<String, dynamic>? metadata,
    String? replyToMessageId,
  }) async {
    try {
      // Content moderation check
      final isAppropriate = await ContentModerationService().autoModerateContent(content);
      if (!isAppropriate) {
        throw Exception('Message contains inappropriate content and cannot be sent.');
      }

      final messageRef = _chatsCollection
          .doc(chatId)
          .collection(AppConstants.messagesCollection)
          .doc();

      final messageData = {
        'chatId': chatId,
        'senderId': senderId,
        'content': content,
        'type': type.toString(),
        'timestamp': FieldValue.serverTimestamp(),
        'metadata': metadata,
        'readBy': [senderId],
        'replyToMessageId': replyToMessageId,
      };

      // Run the transaction to set message and update chat
      await _coreService.firestore.runTransaction((transaction) async {
        transaction.set(messageRef, messageData);

        final chatRef = _chatsCollection.doc(chatId);
        transaction.update(chatRef, {
          'lastMessage': content,
          'lastMessageTime': FieldValue.serverTimestamp(),
        });
      });

      // ✅ Fetch the saved message to get the actual timestamp
      final doc = await messageRef.get();
      final message = Message.fromFirestore(doc);

      // Send notifications for new message
      try {
        // Get chat details and participants
        final chatDoc = await _chatsCollection.doc(chatId).get();
        if (chatDoc.exists) {
          final chatData = chatDoc.data() as Map<String, dynamic>;
          final participants = List<String>.from(chatData['participants'] ?? []);
          final chatName = chatData['name'] ?? 'Chat';
          
          // Get sender name (you might want to fetch this from user collection)
          final senderName = 'User'; // TODO: Fetch actual user name
          
          // Send new message notification
          await _notificationService.notifyNewMessage(
            chatId: chatId,
            chatName: chatName,
            senderId: senderId,
            senderName: senderName,
            messageContent: content,
            recipientIds: participants,
            messageId: message.id,
            replyToMessageId: replyToMessageId,
          );

          // Check for mentions in the message
          final mentionedUserIds = _extractMentions(content, participants);
          if (mentionedUserIds.isNotEmpty) {
            await _notificationService.notifyMention(
              chatId: chatId,
              chatName: chatName,
              senderId: senderId,
              senderName: senderName,
              messageContent: content,
              mentionedUserIds: mentionedUserIds,
              messageId: message.id,
            );
          }
        }
      } catch (notificationError) {
        // Don't fail the message send if notification fails
        debugPrint('Error sending chat notification: $notificationError');
      }

      return message;
    } catch (e) {
      debugPrint('Error sending message: $e');
      rethrow;
    }
  }

  // Marks a message as read
  Future<void> markMessageAsRead(
    String chatId,
    String messageId,
    String userId,
  ) async {
    try {
      await _chatsCollection
          .doc(chatId)
          .collection(AppConstants.messagesCollection)
          .doc(messageId)
          .update({
            'readBy': FieldValue.arrayUnion([userId]),
          });
    } catch (e) {
      debugPrint('Error marking message as read: $e');
      rethrow;
    }
  }

  // Gets chat participants
  Stream<List<ChatParticipant>> getChatParticipants(String chatId) {
    return _chatsCollection
        .doc(chatId)
        .collection(AppConstants.participantsCollection)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) => ChatParticipant.fromFirestore(doc)).toList();
        });
  }

  /// Extract mentioned user IDs from message content
  List<String> _extractMentions(String content, List<String> participants) {
    final mentions = <String>[];
    final mentionPattern = RegExp(r'@(\w+)');
    final matches = mentionPattern.allMatches(content);
    
    for (final match in matches) {
      final mentionedName = match.group(1);
      if (mentionedName != null) {
        // For now, we'll just check if the name matches any participant
        // In a real implementation, you'd want to match against actual user names
        // This is a simplified version
        for (final participantId in participants) {
          // TODO: Implement proper user name matching
          // For now, we'll skip this as we need user data
        }
      }
    }
    
    return mentions;
  }

  // Updates a participant's role
  Future<void> updateParticipantRole(
    String chatId,
    String userId,
    String newRole,
  ) async {
    try {
      await _chatsCollection
          .doc(chatId)
          .collection(AppConstants.participantsCollection)
          .doc(userId)
          .update({'role': newRole});
    } catch (e) {
      debugPrint('Error updating participant role: $e');
      rethrow;
    }
  }

  // Adds participants to a chat
  Future<void> addParticipants(String chatId, List<String> userIds, {String? addedByUserId}) async {
    try {
      // Use a batch to add participants
      final batch = _coreService.firestore.batch();
      final chatRef = _chatsCollection.doc(chatId);
      
      // Update chat participants
      batch.update(chatRef, {'participants': FieldValue.arrayUnion(userIds)});
      
      // Add participant records
      for (final userId in userIds) {
        final participantRef = chatRef.collection(AppConstants.participantsCollection).doc(userId);
        batch.set(participantRef, {
          'role': 'member',
          'joinedAt': FieldValue.serverTimestamp(),
        });
      }
      
      await batch.commit();

      // Send notifications for added participants
      try {
        final chatDoc = await _chatsCollection.doc(chatId).get();
        if (chatDoc.exists) {
          final chatData = chatDoc.data() as Map<String, dynamic>;
          final chatName = chatData['name'] ?? 'Chat';
          final addedByUserName = 'User'; // TODO: Fetch actual user name
          
          await _notificationService.notifyAddedToChat(
            chatId: chatId,
            chatName: chatName,
            addedByUserId: addedByUserId ?? 'system',
            addedByUserName: addedByUserName,
            addedUserIds: userIds,
          );
        }
      } catch (notificationError) {
        debugPrint('Error sending add participants notification: $notificationError');
      }
    } catch (e) {
      debugPrint('Error adding participants: $e');
      rethrow;
    }
  }

  // Removes participants from a chat
  Future<void> removeParticipants(String chatId, List<String> userIds) async {
    try {
      // Use a batch to remove participants
      final batch = _coreService.firestore.batch();
      final chatRef = _chatsCollection.doc(chatId);

      // Update chat participants
      batch.update(chatRef, {'participants': FieldValue.arrayRemove(userIds)});

      // Remove participant records
      for (final userId in userIds) {
        final participantRef = chatRef.collection(AppConstants.participantsCollection).doc(userId);
        batch.delete(participantRef);
      }

      await batch.commit();
    } catch (e) {
      debugPrint('Error removing participants: $e');
      rethrow;
    }
  }


  Future<void> createBroadcastMessage({
    required String senderId,
    required String content,
    required List<String> recipients,
    Map<String, dynamic>? metadata,
  }) async {
    debugPrint('[createBroadcastMessage] Called with senderId: "$senderId", content: "$content", recipients: $recipients');

    try {
      if (senderId.trim().isEmpty) {
        throw ArgumentError('[createBroadcastMessage] senderId must not be empty');
      }
      if (content.trim().isEmpty) {
        throw ArgumentError('[createBroadcastMessage] content must not be empty');
      }
      if (recipients.isEmpty || recipients.any((id) => id.trim().isEmpty)) {
        throw ArgumentError('[createBroadcastMessage] recipients must not contain empty strings');
      }

      final batch = _coreService.firestore.batch();
      final String broadcastId = const Uuid().v4();
      for (final recipientId in recipients) {
        final chatRef = _chatsCollection.doc();
        final participants = [senderId, recipientId];
        debugPrint('[createBroadcastMessage] Creating chat for recipient: $recipientId, chatId: ${chatRef.id}');

        // Create chat
        batch.set(chatRef, {
          'broadcastId': broadcastId,
          'name': 'Broadcast Message',
          'type': ChatType.broadcast.toString(),
          'participants': participants,
          'createdBy': senderId,
          'createdAt': FieldValue.serverTimestamp(),
          'lastMessage': content,
          'lastMessageTime': FieldValue.serverTimestamp(),
          'metadata': metadata,
        });
        debugPrint('[createBroadcastMessage] Queued chat creation for: ${chatRef.id}');


        final addedParticipants = <String>[];
        // Add participants
        for (final userId in participants) {
          final participantRef = chatRef.collection(AppConstants.participantsCollection).doc(userId);
          batch.set(participantRef, {
            'role': userId == senderId ? 'admin' : 'viewer',
            'joinedAt': FieldValue.serverTimestamp(),
          });
          addedParticipants.add(userId);
          debugPrint('[createBroadcastMessage] Queued participant add for: ${participantRef.path}');
        }
        debugPrint('[createBroadcastMessage] All participants for chatId ${chatRef.id}: $addedParticipants');

        // ✅ Create the message inside the loop for each recipient's chat
        final messageRef = chatRef.collection(AppConstants.messagesCollection).doc();
        batch.set(messageRef, {
          'id': messageRef.id,
          'senderId': senderId,
          'content': content,
          'timestamp': FieldValue.serverTimestamp(),
          'type': ChatType.broadcast,
        });
        debugPrint('[createBroadcastMessage] Queued message creation for: ${messageRef.path}');
        // Optional: If you uncomment message creation later, add similar logs here.
      }

      // Save a summary of this broadcast
      final broadcastSummaryRef = FirebaseFirestore.instance.collection('broadcasts').doc(broadcastId);
      batch.set(broadcastSummaryRef, {
        'id': broadcastId,
        'senderId': senderId,
        'message': content,
        'recipientIds': recipients,
        'metadata': metadata,
        'createdAt': FieldValue.serverTimestamp(),
      });
      debugPrint('[createBroadcastMessage] Queued broadcast summary creation for: $broadcastId');

      await batch.commit();
      debugPrint('[createBroadcastMessage] Batch committed successfully');
    } catch (e, stackTrace) {
      debugPrint('Error creating broadcast message: $e\n$stackTrace');
      rethrow;
    }
  }

  //
  // // Creates broadcast messages
  // Future<void> createBroadcastMessage({
  //   required String senderId,
  //   required String content,
  //   required List<String> recipients,
  //   Map<String, dynamic>? metadata,
  // }) async {
  //   try {
  //     // Use a batch to create broadcast messages
  //     final batch = _coreService.firestore.batch();
  //
  //     // Create individual chats for each recipient
  //     for (final recipientId in recipients) {
  //       final chatRef = _chatsCollection.doc();
  //       final participants = [senderId, recipientId];
  //
  //       // Create chat
  //       batch.set(chatRef, {
  //         'name': 'Broadcast Message',
  //         'type': ChatType.broadcast.toString(),
  //         'participants': participants,
  //         'createdBy': senderId,
  //         'createdAt': FieldValue.serverTimestamp(),
  //         'lastMessage': content,
  //         'lastMessageTime': FieldValue.serverTimestamp(),
  //         'metadata': metadata,
  //       });
  //
  //       // Add participants
  //       for (final userId in participants) {
  //         final participantRef = chatRef.collection(AppConstants.participantsCollection).doc(userId);
  //         batch.set(participantRef, {
  //           'role': userId == senderId ? 'admin' : 'viewer',
  //           'joinedAt': FieldValue.serverTimestamp(),
  //         });
  //       }
  //       //
  //       // // Add message
  //       // final messageRef = chatRef.collection(AppConstants.messagesCollection).doc();
  //       // batch.set(messageRef, {
  //       //   'chatId': chatRef.id,
  //       //   'senderId': senderId,
  //       //   'content': content,
  //       //   'type': MessageType.text.toString(),
  //       //   'timestamp': FieldValue.serverTimestamp(),
  //       //   'metadata': metadata,
  //       //   'readBy': [senderId],
  //       // });
  //     }
  //
  //     await batch.commit();
  //   } catch (e) {
  //     debugPrint('Error creating broadcast message: $e');
  //     rethrow;
  //   }
  // }
  //

  // Gets a chat by ID
  Future<Chat?> getChat(String chatId) async {
    try {
      final doc = await _chatsCollection.doc(chatId).get();
      if (!doc.exists) return null;
      return Chat.fromFirestore(doc);
    } catch (e) {
      debugPrint('Error getting chat: $e');
      rethrow;
    }
  }

  // Deletes a chat
  Future<void> deleteChat(String chatId) async {
    try {
      // Get all messages in the chat
      final messagesSnapshot = await _chatsCollection
          .doc(chatId)
          .collection(AppConstants.messagesCollection)
          .get();
          
      // Get all participants in the chat
      final participantsSnapshot = await _chatsCollection
          .doc(chatId)
          .collection(AppConstants.participantsCollection)
          .get();
          
      // Use a batch to delete everything
      final batch = _coreService.firestore.batch();
      
      // Delete all messages
      for (final doc in messagesSnapshot.docs) {
        batch.delete(doc.reference);
      }
      
      // Delete all participants
      for (final doc in participantsSnapshot.docs) {
        batch.delete(doc.reference);
      }
      
      // Delete the chat document
      batch.delete(_chatsCollection.doc(chatId));
      
      await batch.commit();
    } catch (e) {
      debugPrint('Error deleting chat: $e');
      rethrow;
    }
  }

  // Add a method to delete a message
  Future<void> deleteMessage(String chatId, String messageId) async {
    try {
      final messageRef = _chatsCollection
          .doc(chatId)
          .collection(AppConstants.messagesCollection)
          .doc(messageId);
          
      // Get the message to check if it's the last message
      final messageDoc = await messageRef.get();
      if (!messageDoc.exists) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          message: 'Message not found',
          code: 'not-found',
        );
      }
      
      final message = Message.fromFirestore(messageDoc);
      
      // Delete the message first
      await messageRef.delete();
      
      // Then update the chat's last message if needed
      final chatRef = _chatsCollection.doc(chatId);
      final chatDoc = await chatRef.get();
      
      if (chatDoc.exists) {
        final chat = Chat.fromFirestore(chatDoc);
        
        // If this was the last message, update the chat with the previous message
        if (chat.lastMessage == message.content) {
          // Get the previous message
          final previousMessagesQuery = await _chatsCollection
              .doc(chatId)
              .collection(AppConstants.messagesCollection)
              .orderBy('timestamp', descending: true)
              .limit(1)
              .get();
              
          if (previousMessagesQuery.docs.isNotEmpty) {
            final previousMessage = Message.fromFirestore(previousMessagesQuery.docs.first);
            await chatRef.update({
              'lastMessage': previousMessage.content,
              'lastMessageTime': previousMessage.timestamp,
            });
          } else {
            // No messages left, clear the last message
            await chatRef.update({
              'lastMessage': null,
              'lastMessageTime': null,
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Error deleting message: $e');
      rethrow;
    }
  }

  // Add a helper method to check if required indexes exist
  Future<bool> checkRequiredIndexes() async {
    try {
      // Try a query that requires the index
      await _chatsCollection
          .where('participants', arrayContains: 'test')
          .orderBy('lastMessageTime', descending: true)
          .limit(1)
          .get();
      return true;
    } catch (e) {
      if (e.toString().contains('FAILED_PRECONDITION') || 
          e.toString().contains('requires an index')) {
        return false;
      }
      // Other errors are not related to indexes
      return true;
    }
  }
  // Add this method to the ChatService class

// Updates a group name
  Future<void> updateGroupName(String chatId, String newName) async {
    try {
      await _chatsCollection.doc(chatId).update({'name': newName});
    } catch (e) {
      debugPrint('Error updating group name: $e');
      rethrow;
    }
  }

  Future<void> toggleMessageLike(String chatId, String messageId, String userId) async {
    final messageRef = _chatsCollection
        .doc(chatId)
        .collection(AppConstants.messagesCollection)
        .doc(messageId);
    final messageDoc = await messageRef.get();
    
    if (!messageDoc.exists) {
      throw Exception('Message not found');
    }

    final message = Message.fromFirestore(messageDoc);
    final currentLikes = message.likedBy ?? [];
    
    if (currentLikes.contains(userId)) {
      // Unlike
      await messageRef.update({
        'likedBy': FieldValue.arrayRemove([userId])
      });
    } else {
      // Like
      await messageRef.update({
        'likedBy': FieldValue.arrayUnion([userId])
      });
    }
  }

  Stream<Message> getMessageStream(String chatId, String messageId) {
    return _chatsCollection
        .doc(chatId)
        .collection(AppConstants.messagesCollection)
        .doc(messageId)
        .snapshots()
        .map((doc) => Message.fromFirestore(doc));
  }

  /// Dispose of service resources
  void dispose() {
    debugPrint('🔄 Disposing ChatService resources');
    
    // Clear any cached data or resources
    // Note: This service doesn't maintain persistent state that needs disposal
    // but we include this for consistency and future extensibility
    
    debugPrint('✅ ChatService resources disposed successfully');
  }
}
