import 'package:cloud_firestore/cloud_firestore.dart';

enum ChatType { direct, group, broadcast }

enum MessageType { text, image, video, file, audio }

class Chat {
  final String id;
  final String name;
  final ChatType type;
  final List<String> participants;
  final String createdBy;
  final DateTime createdAt;
  final String? lastMessage;
  final DateTime? lastMessageTime;
  final Map<String, dynamic>? metadata;
  final String? broadcastId;

  Chat({
    required this.id,
    required this.name,
    required this.type,
    required this.participants,
    required this.createdBy,
    required this.createdAt,
    this.lastMessage,
    this.lastMessageTime,
    this.metadata,
    this.broadcastId,  // NEW
  });

  factory Chat.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Chat.fromMap(doc.id, data);
  }

  factory Chat.fromMap(String id, Map<String, dynamic> data) {
    return Chat(
      id: id,
      name: data['name'] ?? '',
      type: _chatTypeFromString(data['type']),
      participants: List<String>.from(data['participants'] ?? []),
      createdBy: data['createdBy'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastMessage: data['lastMessage'],
      lastMessageTime: (data['lastMessageTime'] as Timestamp?)?.toDate(),
      metadata: data['metadata'],
      broadcastId: data['broadcastId'], // NEW
    );
  }
  @override
  String toString() {
    return '''
Chat {
  id: $id,
  name: $name,
  type: $type,
  participants: $participants,
  createdBy: $createdBy,
  createdAt: $createdAt,
  lastMessage: $lastMessage,
  lastMessageTime: $lastMessageTime,
  metadata: $metadata,
  broadcastId: $broadcastId
}''';
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'type': type.toString(),
      'participants': participants,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastMessage': lastMessage,
      'lastMessageTime': lastMessageTime != null ? Timestamp.fromDate(lastMessageTime!) : null,
      'metadata': metadata,
      'broadcastId': broadcastId,  // NEW
    };
  }

  static ChatType _chatTypeFromString(String? typeStr) {
    if (typeStr == null) return ChatType.direct;
    
    switch (typeStr) {
      case 'ChatType.direct':
        return ChatType.direct;
      case 'ChatType.group':
        return ChatType.group;
      case 'ChatType.broadcast':
        return ChatType.broadcast;
      default:
        return ChatType.direct;
    }
  }
}

class Message {
  final String id;
  final String chatId;
  final String senderId;
  final String content;
  final MessageType type;
  final DateTime timestamp;
  final List<String>? readBy;
  final Map<String, dynamic>? metadata;
  final List<String>? likedBy;
  final String? replyToMessageId;

  Message({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.content,
    required this.type,
    required this.timestamp,
    this.readBy,
    this.metadata,
    this.likedBy,
    this.replyToMessageId,
  });

  factory Message.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Message.fromMap(doc.id, data);
  }

  factory Message.fromMap(String id, Map<String, dynamic> data) {
    return Message(
      id: id,
      chatId: data['chatId'] ?? '',
      senderId: data['senderId'] ?? '',
      content: data['content'] ?? '',
      type: _messageTypeFromString(data['type']),
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      readBy: data['readBy'] != null ? List<String>.from(data['readBy']) : null,
      metadata: data['metadata'],
      likedBy: data['likedBy'] != null ? List<String>.from(data['likedBy']) : null,
      replyToMessageId: data['replyToMessageId'] as String?,
    );
  }

  @override
  String toString() {
    return '''
Message {
  id: $id,
  chatId: $chatId,
  senderId: $senderId,
  content: $content,
  type: $type,
  timestamp: $timestamp,
  readBy: $readBy,
  metadata: $metadata,
  likedBy: $likedBy,
  replyToMessageId: $replyToMessageId
}''';
  }

  Map<String, dynamic> toMap() {
    return {
      'chatId': chatId,
      'senderId': senderId,
      'content': content,
      'type': type.toString(),
      'timestamp': Timestamp.fromDate(timestamp),
      'readBy': readBy,
      'metadata': metadata,
      'likedBy': likedBy,
      if (replyToMessageId != null) 'replyToMessageId': replyToMessageId,
    };
  }

  static MessageType _messageTypeFromString(String? typeStr) {
    if (typeStr == null) return MessageType.text;
    
    switch (typeStr) {
      case 'MessageType.text':
        return MessageType.text;
      case 'MessageType.image':
        return MessageType.image;
      case 'MessageType.video':
        return MessageType.video;
      case 'MessageType.file':
        return MessageType.file;
      case 'MessageType.audio':
        return MessageType.audio;
      default:
        return MessageType.text;
    }
  }
}

class ChatParticipant {
  final String userId;
  final String role;
  final DateTime joinedAt;

  ChatParticipant({
    required this.userId,
    required this.role,
    required this.joinedAt,
  });
  @override
  String toString() {
    return '''
ChatParticipant {
  userId: $userId,
  role: $role,
  joinedAt: $joinedAt
}''';
  }

  factory ChatParticipant.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ChatParticipant(
      userId: doc.id,
      role: data['role'] ?? 'member',
      joinedAt: (data['joinedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'role': role,
      'joinedAt': Timestamp.fromDate(joinedAt),
    };
  }

}
