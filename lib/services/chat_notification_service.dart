import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class ChatNotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Cache for admin users to avoid repeated queries
  List<String>? _adminUserIds;
  DateTime? _adminCacheTimestamp;
  static const Duration _adminCacheExpiry = Duration(minutes: 5);

  // Collection reference
  CollectionReference get _notificationsCollection =>
      _firestore.collection('notifications');

  /// Create multiple chat notifications in batch for better performance
  Future<void> createChatNotificationsBatch({
    required List<Map<String, dynamic>> notifications,
  }) async {
    if (notifications.isEmpty) return;

    try {
      final batch = _firestore.batch();
      
      for (final notification in notifications) {
        final docRef = _notificationsCollection.doc();
        batch.set(docRef, notification);
      }
      
      await batch.commit();
    } catch (e) {
      debugPrint('Error creating chat notifications batch: $e');
      // Don't throw here as notification failure shouldn't break the main flow
    }
  }

  /// Create a single chat notification (for backward compatibility)
  Future<void> createChatNotification({
    required String userId,
    required String title,
    required String message,
    required String type,
    required Map<String, dynamic> data,
    String priority = 'normal',
  }) async {
    try {
      await _notificationsCollection.add({
        'userId': userId,
        'title': title,
        'message': message,
        'type': type,
        'priority': priority,
        'data': data,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error creating chat notification: $e');
      // Don't throw here as notification failure shouldn't break the main flow
    }
  }

  /// Optimized notification for new message in chat
  Future<void> notifyNewMessage({
    required String chatId,
    required String chatName,
    required String senderId,
    required String senderName,
    required String messageContent,
    required List<String> recipientIds,
    required String messageId,
    String? replyToMessageId,
  }) async {
    try {
      // Filter out sender and prepare notifications in batch
      final notifications = <Map<String, dynamic>>[];
      final truncatedMessage = _truncateMessage(messageContent);
      
      for (final recipientId in recipientIds) {
        if (recipientId != senderId) {
          notifications.add({
            'userId': recipientId,
            'title': 'New Message from $senderName',
            'message': truncatedMessage,
            'type': 'new_message',
            'priority': 'high',
            'data': {
              'chatId': chatId,
              'chatName': chatName,
              'senderId': senderId,
              'senderName': senderName,
              'messageId': messageId,
              'messageContent': messageContent,
              'replyToMessageId': replyToMessageId,
              'action': 'new_message',
            },
            'read': false,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }
      
      // Send all notifications in a single batch operation
      if (notifications.isNotEmpty) {
        await createChatNotificationsBatch(notifications: notifications);
      }
    } catch (e) {
      debugPrint('Error sending new message notification: $e');
      // Don't throw here as notification failure shouldn't break the main flow
    }
  }

  /// Optimized notification for mention in message
  Future<void> notifyMention({
    required String chatId,
    required String chatName,
    required String senderId,
    required String senderName,
    required String messageContent,
    required List<String> mentionedUserIds,
    required String messageId,
  }) async {
    try {
      final notifications = <Map<String, dynamic>>[];
      final truncatedMessage = _truncateMessage(messageContent);
      
      for (final mentionedUserId in mentionedUserIds) {
        if (mentionedUserId != senderId) {
          notifications.add({
            'userId': mentionedUserId,
            'title': 'You were mentioned by $senderName',
            'message': 'You were mentioned in "$chatName": $truncatedMessage',
            'type': 'message_mention',
            'priority': 'high',
            'data': {
              'chatId': chatId,
              'chatName': chatName,
              'senderId': senderId,
              'senderName': senderName,
              'messageId': messageId,
              'messageContent': messageContent,
              'action': 'mentioned',
            },
            'read': false,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }
      
      if (notifications.isNotEmpty) {
        await createChatNotificationsBatch(notifications: notifications);
      }
    } catch (e) {
      debugPrint('Error sending mention notification: $e');
      // Don't throw here as notification failure shouldn't break the main flow
    }
  }

  /// Optimized notification for added to chat
  Future<void> notifyAddedToChat({
    required String chatId,
    required String chatName,
    required String addedByUserId,
    required String addedByUserName,
    required List<String> addedUserIds,
  }) async {
    try {
      final notifications = <Map<String, dynamic>>[];
      
      for (final addedUserId in addedUserIds) {
        notifications.add({
          'userId': addedUserId,
          'title': 'Added to Chat',
          'message': '$addedByUserName added you to "$chatName"',
          'type': 'added_to_chat',
          'priority': 'medium',
          'data': {
            'chatId': chatId,
            'chatName': chatName,
            'addedByUserId': addedByUserId,
            'addedByUserName': addedByUserName,
            'action': 'added_to_chat',
          },
          'read': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      
      if (notifications.isNotEmpty) {
        await createChatNotificationsBatch(notifications: notifications);
      }
    } catch (e) {
      debugPrint('Error sending added to chat notification: $e');
      // Don't throw here as notification failure shouldn't break the main flow
    }
  }

  /// Optimized notification for removed from chat
  Future<void> notifyRemovedFromChat({
    required String chatId,
    required String chatName,
    required String removedByUserId,
    required String removedByUserName,
    required String removedUserId,
  }) async {
    try {
      await createChatNotification(
        userId: removedUserId,
        title: 'Removed from Chat',
        message: '$removedByUserName removed you from "$chatName"',
        type: 'removed_from_chat',
        data: {
          'chatId': chatId,
          'chatName': chatName,
          'removedByUserId': removedByUserId,
          'removedByUserName': removedByUserName,
          'action': 'removed_from_chat',
        },
        priority: 'medium',
      );
    } catch (e) {
      debugPrint('Error sending removed from chat notification: $e');
      // Don't throw here as notification failure shouldn't break the main flow
    }
  }

  /// Optimized notification for chat role change
  Future<void> notifyRoleChanged({
    required String chatId,
    required String chatName,
    required String changedByUserId,
    required String changedByUserName,
    required String targetUserId,
    required String newRole,
  }) async {
    try {
      await createChatNotification(
        userId: targetUserId,
        title: 'Role Changed',
        message: '$changedByUserName changed your role to $newRole in "$chatName"',
        type: 'role_changed',
        data: {
          'chatId': chatId,
          'chatName': chatName,
          'changedByUserId': changedByUserId,
          'changedByUserName': changedByUserName,
          'newRole': newRole,
          'action': 'role_changed',
        },
        priority: 'medium',
      );
    } catch (e) {
      debugPrint('Error sending role change notification: $e');
      // Don't throw here as notification failure shouldn't break the main flow
    }
  }

  /// Optimized notification for chat name change
  Future<void> notifyChatNameChanged({
    required String chatId,
    required String oldChatName,
    required String newChatName,
    required String changedByUserId,
    required String changedByUserName,
    required List<String> participantIds,
  }) async {
    try {
      final notifications = <Map<String, dynamic>>[];
      
      for (final participantId in participantIds) {
        if (participantId != changedByUserId) {
          notifications.add({
            'userId': participantId,
            'title': 'Chat Name Changed',
            'message': '$changedByUserName renamed "$oldChatName" to "$newChatName"',
            'type': 'chat_name_changed',
            'priority': 'low',
            'data': {
              'chatId': chatId,
              'oldChatName': oldChatName,
              'newChatName': newChatName,
              'changedByUserId': changedByUserId,
              'changedByUserName': changedByUserName,
              'action': 'name_changed',
            },
            'read': false,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }
      
      if (notifications.isNotEmpty) {
        await createChatNotificationsBatch(notifications: notifications);
      }
    } catch (e) {
      debugPrint('Error sending chat name change notification: $e');
      // Don't throw here as notification failure shouldn't break the main flow
    }
  }

  /// Optimized notification for message reaction
  Future<void> notifyMessageReaction({
    required String chatId,
    required String chatName,
    required String messageSenderId,
    required String messageSenderName,
    required String messageContent,
    required String reactionUserId,
    required String reactionUserName,
    required String reaction,
    required String messageId,
  }) async {
    try {
      if (messageSenderId != reactionUserId) {
        await createChatNotification(
          userId: messageSenderId,
          title: 'New Reaction',
          message: '$reactionUserName reacted with $reaction to your message',
          type: 'message_reaction',
          data: {
            'chatId': chatId,
            'chatName': chatName,
            'messageId': messageId,
            'messageContent': messageContent,
            'reactionUserId': reactionUserId,
            'reactionUserName': reactionUserName,
            'reaction': reaction,
            'action': 'reacted',
          },
          priority: 'low',
        );
      }
    } catch (e) {
      debugPrint('Error sending message reaction notification: $e');
      // Don't throw here as notification failure shouldn't break the main flow
    }
  }

  /// Optimized notification for chat invitation
  Future<void> notifyChatInvitation({
    required String chatId,
    required String chatName,
    required String invitedByUserId,
    required String invitedByUserName,
    required List<String> invitedUserIds,
  }) async {
    try {
      final notifications = <Map<String, dynamic>>[];
      
      for (final invitedUserId in invitedUserIds) {
        notifications.add({
          'userId': invitedUserId,
          'title': 'Chat Invitation',
          'message': '$invitedByUserName invited you to join "$chatName"',
          'type': 'chat_invitation',
          'priority': 'medium',
          'data': {
            'chatId': chatId,
            'chatName': chatName,
            'invitedByUserId': invitedByUserId,
            'invitedByUserName': invitedByUserName,
            'action': 'invited',
          },
          'read': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      
      if (notifications.isNotEmpty) {
        await createChatNotificationsBatch(notifications: notifications);
      }
    } catch (e) {
      debugPrint('Error sending chat invitation notification: $e');
      // Don't throw here as notification failure shouldn't break the main flow
    }
  }

  /// Optimized notification for chat deletion
  Future<void> notifyChatDeleted({
    required String chatId,
    required String chatName,
    required String deletedByUserId,
    required String deletedByUserName,
    required List<String> participantIds,
  }) async {
    try {
      final notifications = <Map<String, dynamic>>[];
      
      for (final participantId in participantIds) {
        if (participantId != deletedByUserId) {
          notifications.add({
            'userId': participantId,
            'title': 'Chat Deleted',
            'message': '$deletedByUserName deleted "$chatName"',
            'type': 'chat_deleted',
            'priority': 'high',
            'data': {
              'chatId': chatId,
              'chatName': chatName,
              'deletedByUserId': deletedByUserId,
              'deletedByUserName': deletedByUserName,
              'action': 'deleted',
            },
            'read': false,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }
      
      if (notifications.isNotEmpty) {
        await createChatNotificationsBatch(notifications: notifications);
      }
    } catch (e) {
      debugPrint('Error sending chat deleted notification: $e');
      // Don't throw here as notification failure shouldn't break the main flow
    }
  }

  /// Optimized notification for admins with caching
  Future<void> _createAdminNotification({
    required String title,
    required String message,
    required String type,
    Map<String, dynamic>? data,
  }) async {
    try {
      // Use cached admin IDs if available and not expired
      List<String> adminIds = await _getCachedAdminUserIds();
      
      if (adminIds.isNotEmpty) {
        final notifications = <Map<String, dynamic>>[];
        
        for (final adminId in adminIds) {
          notifications.add({
            'userId': adminId,
            'title': title,
            'message': message,
            'type': type,
            'priority': 'medium',
            'data': data ?? {},
            'read': false,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
        
        if (notifications.isNotEmpty) {
          await createChatNotificationsBatch(notifications: notifications);
        }
      }
    } catch (e) {
      debugPrint('Error creating admin notification: $e');
      // Don't throw here as notification failure shouldn't break the main flow
    }
  }

  /// Get cached admin user IDs or fetch from database
  Future<List<String>> _getCachedAdminUserIds() async {
    final now = DateTime.now();
    
    // Return cached data if not expired
    if (_adminUserIds != null && 
        _adminCacheTimestamp != null &&
        now.difference(_adminCacheTimestamp!) < _adminCacheExpiry) {
      return _adminUserIds!;
    }
    
    try {
      // Fetch admin users from database
      final adminQuery = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'admin')
          .get();

      _adminUserIds = adminQuery.docs.map((doc) => doc.id).toList();
      _adminCacheTimestamp = now;
      
      return _adminUserIds!;
    } catch (e) {
      debugPrint('Error fetching admin user IDs: $e');
      return [];
    }
  }

  /// Clear admin cache (useful for testing or manual refresh)
  void clearAdminCache() {
    _adminUserIds = null;
    _adminCacheTimestamp = null;
  }

  /// Helper method to truncate messages efficiently
  String _truncateMessage(String message, {int maxLength = 50}) {
    if (message.length <= maxLength) return message;
    return '${message.substring(0, maxLength)}...';
  }
} 