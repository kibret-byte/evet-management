import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_event/models/chat.dart';
import 'package:final_event/models/user_detail.dart';
import '../../providers/auth_provider.dart';
import 'package:final_event/services/chat_service.dart';
import 'package:final_event/services/user_service.dart';
import 'package:final_event/constants/app_constants.dart';
import 'package:final_event/widgets/chat/message_input.dart';
import 'package:final_event/widgets/chat/chat_bubble.dart';
import 'package:final_event/utils/firebase_error_handler.dart';
import 'package:final_event/widgets/chat/chat_pattern_background.dart';
import 'package:final_event/utils/safe_context.dart';

class ChatRoomScreen extends StatefulWidget {
  final Chat chat;

  const ChatRoomScreen({super.key, required this.chat});

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final _scrollController = ScrollController();
  final _messageController = TextEditingController();
  final _chatService = ChatService();
  final _userService = UserService();
  final Map<String, UserDetails> _userCache = {};
  final Map<String, bool> _messageLikes = {};
  final Map<String, int> _messageLikeCounts = {};
  bool _isLoading = false;
  Message? _replyToMessage;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    for (final userId in widget.chat.participants) {
      if (!_userCache.containsKey(userId)) {
        try {
          final userDetails = await _userService.getUserDetails(userId);
          if (mounted && userDetails != null) {
            setState(() {
              _userCache[userId] = userDetails;
            });
          }
        } catch (e) {
          debugPrint('Error loading user data: $e');
        }
      }
    }
  }

  Future<void> _sendMessage(String content, {String? replyToMessageId}) async {
    if (content.trim().isEmpty) return;

    final userId = context.read<AuthProviderAuth>().user?.uid;
    if (userId == null) return;

    try {
      await _chatService.sendMessage(
        chatId: widget.chat.id,
        senderId: userId,
        content: content,
        type: MessageType.text,
        replyToMessageId: replyToMessageId,
      );
    } catch (e) {
      if (mounted) {
        SafeContext.of(context).showSnackBar(
          SnackBar(content: Text('Error sending message: $e')),
        );
      }
    }
  }

  Future<void> _sendFileMessage(String fileUrl, String fileName) async {
    final userId = context.read<AuthProviderAuth>().user?.uid;
    if (userId == null) return;

    setState(() => _isLoading = true);

    try {
      // Determine message type based on file extension
      MessageType type = MessageType.file;
      if (fileName.toLowerCase().endsWith('.m4a') || fileName.toLowerCase().endsWith('.aac') || fileName.toLowerCase().endsWith('.mp3') || fileName.toLowerCase().endsWith('.wav')) {
        type = MessageType.audio;
      }
      await _chatService.sendMessage(
        chatId: widget.chat.id,
        senderId: userId,
        content: fileUrl,
        type: type,
        metadata: {'fileName': fileName},
      );
      _scrollToTop();
    } catch (e) {
      if (mounted) {
        SafeContext.of(context).showSnackBar(
          SnackBar(content: Text('Error sending file: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _toggleLike(Message message) async {
    final userId = context.read<AuthProviderAuth>().user?.uid;
    if (userId == null) return;

    try {
      await _chatService.toggleMessageLike(
        widget.chat.id,
        message.id,
        userId,
      );
    } catch (e) {
      if (mounted) {
        SafeContext.of(context).showSnackBar(
          SnackBar(content: Text('Error toggling like: $e')),
        );
      }
    }
  }

  void _showMessageOptions(Message message) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.delete),
                title: const Text('Delete Message'),
                onTap: () {
                  Navigator.pop(context);
                  _confirmDeleteMessage(message);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmDeleteMessage(Message message) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Message?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (shouldDelete != true) return;

    try {
      await _chatService.deleteMessage(widget.chat.id, message.id);
      if (mounted) {
        SafeContext.of(context).showSnackBar(
          const SnackBar(content: Text('Message deleted')),
        );
      }
    } catch (e) {
      if (mounted) {
        SafeContext.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting message: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.read<AuthProviderAuth>().user?.uid;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.chat.name),
      ),
      body: ChatPatternBackground(
        child: Stack(
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFF5F7FA), // very light gray
                    Color(0xFFE8ECF3), // slightly darker light gray
                  ],
                ),
              ),
            ),
            Column(
              children: [
                if (_replyToMessage != null)
                  _buildReplyPreview(),
                Expanded(
                  child: StreamBuilder<List<Message>>(
                    stream: _chatService.getChatMessages(widget.chat.id),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (snapshot.hasError) {
                        return Center(
                          child: Text('Error: \\${snapshot.error}'),
                        );
                      }

                      if (!snapshot.hasData || snapshot.data!.isEmpty) {
                        return const Center(
                          child: Text('No messages yet'),
                        );
                      }

                      final messages = snapshot.data!;
                      // Build a map for fast lookup of replied-to messages
                      final Map<String, Message> messageMap = {
                        for (var m in messages) m.id: m
                      };

                      return ListView.builder(
                        controller: _scrollController,
                        reverse: true,
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final message = messages[index];
                          final isMe = message.senderId == userId;
                          final isLiked = message.likedBy?.contains(userId) ?? false;
                          final likeCount = message.likedBy?.length ?? 0;

                          // Find the replied-to message and sender
                          Message? repliedToMessage;
                          UserDetails? repliedToSender;
                          if (message.replyToMessageId != null) {
                            repliedToMessage = messageMap[message.replyToMessageId!];
                            if (repliedToMessage != null) {
                              repliedToSender = _userCache[repliedToMessage.senderId];
                            }
                          }

                          return ChatBubble(
                            message: message,
                            sender: _userCache[message.senderId],
                            isMe: isMe,
                            onLongPress: () => _showMessageOptions(message),
                            onReply: () {
                              setState(() {
                                _replyToMessage = message;
                              });
                            },
                            onLike: () => _toggleLike(message),
                            isLiked: isLiked,
                            likeCount: likeCount,
                            repliedToMessage: repliedToMessage,
                            repliedToSender: repliedToSender,
                            allParticipantIds: widget.chat.participants,
                          );
                        },
                      );
                    },
                  ),
                ),
                MessageInput(
                  onSendMessage: _sendMessage,
                  onSendFile: _sendFileMessage,
                  isLoading: _isLoading,
                  hintText: 'Message \\${widget.chat.name}...',
                  replyToMessage: _replyToMessage,
                  onCancelReply: () {
                    setState(() {
                      _replyToMessage = null;
                    });
                  },
                  replyToSender: _replyToMessage != null ? _userCache[_replyToMessage!.senderId] : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReplyPreview() {
    return Container(
      color: Colors.grey[200],
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Replying to',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 2),
                Text(
                  _replyToMessage?.content ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () {
              setState(() {
                _replyToMessage = null;
              });
            },
          ),
        ],
      ),
    );
  }

  void _showGroupInfo(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(AppConstants.defaultPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Group Info',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Text(
                'Group Name: ${widget.chat.name}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Created: ${_formatDate(widget.chat.createdAt)}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              const Text('Participants:'),
              const SizedBox(height: 8),
              Expanded(
                child: StreamBuilder<List<ChatParticipant>>(
                  stream: ChatService().getChatParticipants(widget.chat.id),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    
                    final participants = snapshot.data!;
                    return ListView.builder(
                      itemCount: participants.length,
                      itemBuilder: (context, index) {
                        final participant = participants[index];
                        return ListTile(
                          leading: CircleAvatar(
                            child: Text(participant.userId[0].toUpperCase()),
                          ),
                          title: Text(participant.userId),
                          subtitle: Text('Role: ${participant.role}'),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
