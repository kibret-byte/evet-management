import 'package:flutter/foundation.dart';
import 'package:final_event/models/chat.dart';
import 'package:final_event/services/chat_service.dart';

class ChatProvider extends ChangeNotifier {
  final ChatService _chatService = ChatService();
  
  // Typing indicators
  final Map<String, Map<String, bool>> _typingUsers = {};
  
  // Get typing users for a specific chat
  Map<String, bool> getTypingUsers(String chatId) {
    return _typingUsers[chatId] ?? {};
  }
  
  // Check if anyone is typing in a specific chat
  bool isAnyoneTyping(String chatId) {
    final typingUsers = _typingUsers[chatId];
    return typingUsers != null && typingUsers.values.any((isTyping) => isTyping);
  }
  
  // Get the name of the first user who is typing
  String? getTypingUserName(String chatId, Map<String, String> userNames) {
    final typingUsers = _typingUsers[chatId];
    if (typingUsers == null) return null;
    
    final typingUserId = typingUsers.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .firstOrNull;
        
    return typingUserId != null ? userNames[typingUserId] : null;
  }
  
  // Set typing status for a user in a chat
  Future<void> setTypingStatus(String chatId, String userId, bool isTyping) async {
    if (!_typingUsers.containsKey(chatId)) {
      _typingUsers[chatId] = {};
    }
    
    if (_typingUsers[chatId]![userId] != isTyping) {
      _typingUsers[chatId]![userId] = isTyping;
      notifyListeners();
      
      // TODO: Update typing status in Firestore for real-time updates
      // This would typically be done using a Firestore document to track typing status
    }
  }
  
  // Clear typing status when a message is sent
  void clearTypingStatus(String chatId, String userId) {
    if (_typingUsers.containsKey(chatId) && _typingUsers[chatId]!.containsKey(userId)) {
      _typingUsers[chatId]![userId] = false;
      notifyListeners();
    }
  }
  
  // Mark all messages in a chat as read
  Future<void> markAllMessagesAsRead(String chatId, String userId) async {
    try {
      final messages = await _chatService.getChatMessages(chatId).first;
      
      for (final message in messages) {
        if (message.senderId != userId && 
            (message.readBy == null || !message.readBy!.contains(userId))) {
          await _chatService.markMessageAsRead(chatId, message.id, userId);
        }
      }
    } catch (e) {
      debugPrint('Error marking messages as read: $e');
    }
  }
}
