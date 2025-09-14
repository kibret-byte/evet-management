import 'package:flutter/material.dart';
import 'package:final_event/models/chat.dart';
import 'package:final_event/models/user_detail.dart';
import 'package:final_event/widgets/chat/user_avatar.dart';
import 'package:final_event/widgets/common/report_content_dialog.dart';
import 'package:final_event/widgets/common/block_user_dialog.dart';
import 'package:final_event/models/content_moderation.dart';
import 'package:final_event/services/content_moderation_service.dart';
import 'package:provider/provider.dart';
import 'package:final_event/providers/auth_provider.dart';
import 'package:final_event/utils/safe_context.dart';
import 'package:just_audio/just_audio.dart';

class ChatBubble extends StatefulWidget {
  final Message message;
  final bool isMe;
  final UserDetails? sender;
  final bool showSender;
  final VoidCallback? onLongPress;
  final VoidCallback? onReply;
  final VoidCallback? onLike;
  final bool isLiked;
  final int likeCount;
  final Message? repliedToMessage;
  final UserDetails? repliedToSender;
  final List<String> allParticipantIds;

  const ChatBubble({
    super.key,
    required this.message,
    required this.isMe,
    this.sender,
    this.showSender = false,
    this.onLongPress,
    this.onReply,
    this.onLike,
    this.isLiked = false,
    this.likeCount = 0,
    this.repliedToMessage,
    this.repliedToSender,
    required this.allParticipantIds,
  });

  @override
  State<ChatBubble> createState() => _ChatBubbleState();
}

class _ChatBubbleState extends State<ChatBubble> {
  AudioPlayer? _audioPlayer;
  bool _isPlaying = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  bool _audioError = false;

  @override
  void dispose() {
    _audioPlayer?.dispose();
    super.dispose();
  }

  Future<void> _initAudio() async {
    if (_audioPlayer != null) return;
    _audioPlayer = AudioPlayer();
    try {
      await _audioPlayer!.setUrl(widget.message.content);
      _audioPlayer!.durationStream.listen((d) {
        if (d != null) setState(() => _duration = d);
      });
      _audioPlayer!.positionStream.listen((p) {
        setState(() => _position = p);
      });
      _audioPlayer!.playerStateStream.listen((state) {
        setState(() => _isPlaying = state.playing);
      });
    } catch (e) {
      setState(() => _audioError = true);
    }
  }

  Widget _buildAudioPlayer() {
    if (_audioError) {
      return const Text('Could not play audio', style: TextStyle(color: Colors.red, fontSize: 12));
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow),
          onPressed: () async {
            await _initAudio();
            if (_audioPlayer == null) return;
            if (_isPlaying) {
              await _audioPlayer!.pause();
            } else {
              await _audioPlayer!.play();
            }
          },
        ),
        Expanded(
          child: Slider(
            min: 0,
            max: _duration.inMilliseconds.toDouble(),
            value: _position.inMilliseconds.clamp(0, _duration.inMilliseconds).toDouble(),
            onChanged: (value) async {
              await _initAudio();
              if (_audioPlayer != null) {
                await _audioPlayer!.seek(Duration(milliseconds: value.toInt()));
              }
            },
          ),
        ),
        Text(
          _formatAudioTime(_position, _duration),
          style: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }

  String _formatAudioTime(Duration pos, Duration dur) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final min = twoDigits(pos.inMinutes);
    final sec = twoDigits(pos.inSeconds % 60);
    final dmin = twoDigits(dur.inMinutes);
    final dsec = twoDigits(dur.inSeconds % 60);
    return '$min:$sec/$dmin:$dsec';
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    final isMe = widget.isMe;
    final sender = widget.sender;
    final showSender = widget.showSender;
    final onLongPress = widget.onLongPress;
    final onReply = widget.onReply;
    final onLike = widget.onLike;
    final isLiked = widget.isLiked;
    final likeCount = widget.likeCount;
    final repliedToMessage = widget.repliedToMessage;
    final repliedToSender = widget.repliedToSender;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isMe) ...[
            Padding(
              padding: const EdgeInsets.only(right: 8, top: 2),
              child: sender != null && (sender.displayName != null && sender.displayName!.isNotEmpty)
                  ? CircleAvatar(
                      radius: 20,
                      backgroundColor: Colors.blueGrey[100],
                      child: Text(
                        sender.displayName!.substring(0, sender.displayName!.length >= 2 ? 2 : 1).toUpperCase(),
                        style: const TextStyle(
                          color: Colors.black87,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    )
                  : const CircleAvatar(
                      radius: 20,
                      child: Icon(Icons.person, color: Colors.white),
                    ),
            ),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                if (!isMe && sender != null && sender.displayName != null && sender.displayName!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(left: 2, bottom: 2),
                    child: Text(
                      sender.displayName!,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Color(0xFF3887f7), // Telegram blue
                      ),
                    ),
                  ),
                Row(
                  mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Flexible(
                      child: GestureDetector(
                        onLongPress: () => _showMessageOptions(context),
                        child: Container(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.75,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: isMe
                                ? const Color(0xFFDCF8C6)
                                : Colors.white,
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(20),
                              topRight: const Radius.circular(20),
                              bottomLeft: isMe ? const Radius.circular(20) : const Radius.circular(6),
                              bottomRight: isMe ? const Radius.circular(6) : const Radius.circular(20),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.07),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                            children: [
                              if (repliedToMessage != null)
                                Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isMe ? Colors.grey[200] : Colors.grey[300],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        repliedToSender?.displayName ?? 'Unknown User',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                          color: Colors.black87,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        repliedToMessage.content,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.black87,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (message.type == MessageType.audio)
                                _buildAudioPlayer()
                              else if (message.type == MessageType.file) ...[
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(
                                    message.content,
                                    loadingBuilder: (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return Container(
                                        height: 200,
                                        color: Colors.grey[200],
                                        child: const Center(
                                          child: CircularProgressIndicator(),
                                        ),
                                      );
                                    },
                                    errorBuilder: (context, error, stackTrace) {
                                      return Container(
                                        height: 200,
                                        color: Colors.grey[200],
                                        child: const Center(
                                          child: Icon(Icons.error),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                if (message.metadata?['fileName'] != null) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    message.metadata!['fileName'],
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ],
                              ] else ...[
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      message.content,
                                      style: const TextStyle(
                                        color: Colors.black87,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        Text(
                                          _formatTime(context, message.timestamp),
                                          style: TextStyle(
                                            color: Colors.grey[600],
                                            fontSize: 11,
                                          ),
                                        ),
                                        if (isMe) ...[
                                          const SizedBox(width: 2),
                                          _buildReadStatusIcon(),
                                        ]
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                              const SizedBox(height: 4),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (onReply != null) ...[
                                    const SizedBox(height: 4),
                                    IconButton(
                                      icon: Icon(
                                        Icons.reply,
                                        color: Colors.grey[600],
                                        size: 16,
                                      ),
                                      onPressed: onReply,
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                    ),
                                  ],
                                  const SizedBox(width: 8),
                                  if (onLike != null)
                                    GestureDetector(
                                      onTap: onLike,
                                      child: Row(
                                        children: [
                                          Icon(
                                            isLiked ? Icons.favorite : Icons.favorite_border,
                                            color: isLiked ? Colors.red : Colors.grey[600],
                                            size: 18,
                                          ),
                                          if (likeCount > 0) ...[
                                            const SizedBox(width: 4),
                                            Text(
                                              '$likeCount',
                                              style: TextStyle(
                                                color: Colors.grey[600],
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  const SizedBox(width: 8),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showMessageOptions(BuildContext context) {
    final currentUserId = context.read<AuthProviderAuth>().user?.uid;
    if (currentUserId == null) return;

    // Don't show options for own messages
    if (widget.isMe) return;

    SafeContext.safeShowDialog(
      context,
      (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.report, color: Colors.red),
              title: const Text('Report Message'),
              onTap: () {
                SafeContext.of(context).pop();
                _showReportDialog(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.block, color: Colors.orange),
              title: const Text('Block User'),
              onTap: () {
                SafeContext.of(context).pop();
                _showBlockDialog(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.reply, color: Colors.blue),
              title: const Text('Reply'),
              onTap: () {
                SafeContext.of(context).pop();
                widget.onReply?.call();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showReportDialog(BuildContext context) {
    final currentUserId = context.read<AuthProviderAuth>().user?.uid;
    if (currentUserId == null) return;

    SafeContext.safeShowDialog(
      context,
      (context) => ReportContentDialog(
        contentId: widget.message.id,
        contentType: ContentType.message,
        contentOwnerId: widget.message.senderId,
        reporterId: currentUserId,
      ),
    );
  }

  void _showBlockDialog(BuildContext context) {
    final currentUserId = context.read<AuthProviderAuth>().user?.uid;
    if (currentUserId == null) return;

    SafeContext.safeShowDialog(
      context,
      (context) => BlockUserDialog(
        blockerId: currentUserId,
        blockedUserId: widget.message.senderId,
        blockedUserName: widget.sender?.displayName ?? 'Unknown User',
      ),
    );
  }

  String _formatTime(BuildContext context, DateTime dateTime) {
    final time = TimeOfDay.fromDateTime(dateTime);
    return time.format(context);
  }

  Widget _buildReadStatusIcon() {
    final readBy = widget.message.readBy ?? [];
    final others = widget.allParticipantIds.where((id) => id != widget.message.senderId).toList();
    final isReadByAll = others.isNotEmpty && others.every((id) => readBy.contains(id));
    if (isReadByAll) {
      return const Icon(Icons.done_all, size: 16, color: Colors.blueAccent);
    } else {
      return const Icon(Icons.done, size: 16, color: Colors.grey);
    }
  }
}
