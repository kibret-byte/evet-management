import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import 'package:final_event/models/comment.dart';
import 'package:final_event/services/interaction_service.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:cloud_firestore/cloud_firestore.dart';

class EventCommentsSection extends StatefulWidget {
  final String eventId;

  const EventCommentsSection({
    super.key,
    required this.eventId,
  });

  @override
  State<EventCommentsSection> createState() => _EventCommentsSectionState();
}

class _EventCommentsSectionState extends State<EventCommentsSection> {
  final _commentController = TextEditingController();
  final _interactionService = InteractionService();
  bool _isSubmitting = false;
  Comment? _replyToComment;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _addComment() async {
    final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
    final userId = authProvider.user?.uid;

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to comment')),
      );
      return;
    }

    final comment = _commentController.text.trim();
    if (comment.isEmpty) return;

    setState(() => _isSubmitting = true);

    try {
      await _interactionService.addComment(
        widget.eventId,
        userId,
        comment,
        parentCommentId: _replyToComment?.id,
      );
      _commentController.clear();
      setState(() {
        _replyToComment = null;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error adding comment: $e')),
      );
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  void _setReplyTo(Comment comment) {
    setState(() {
      _replyToComment = comment;
    });
    FocusScope.of(context).requestFocus(FocusNode());
    Future.delayed(const Duration(milliseconds: 100), () {
      FocusScope.of(context).requestFocus(FocusNode());
      FocusScope.of(context).requestFocus(FocusNode());
    });
  }

  void _clearReplyTo() {
    setState(() {
      _replyToComment = null;
    });
  }

  Future<void> _deleteComment(Comment comment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Comment'),
        content: const Text('Are you sure you want to delete this comment?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _interactionService.deleteComment(comment.id, widget.eventId);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Comment deleted successfully')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting comment: $e')),
        );
      }
    }
  }

  Future<void> _editComment(Comment comment) async {
    final controller = TextEditingController(text: comment.content);
    final newContent = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Comment'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Edit your comment...',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (newContent != null && newContent.isNotEmpty && newContent != comment.content) {
      try {
        await _interactionService.updateComment(comment.id, newContent);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Comment updated successfully')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating comment: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authProvider = Provider.of<AuthProviderAuth>(context);
    final isAuthenticated = authProvider.isAuthenticated;
    final currentUserId = authProvider.user?.uid;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section title with comment count
        StreamBuilder<int>(
          stream: _interactionService.getCommentCount(widget.eventId),
          builder: (context, snapshot) {
            final commentCount = snapshot.data ?? 0;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Comments ($commentCount)',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A237E),
                ),
              ),
            );
          },
        ),

        // Reply indicator
        if (_replyToComment != null)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.colorScheme.primary, width: 1),
            ),
            child: Row(
              children: [
                Expanded(
                  child: FutureBuilder<String>(
                    future: _getUserDisplayName(_replyToComment!.userId),
                    builder: (context, snapshot) {
                      final username = snapshot.data ?? '...';
                      return Text(
                        'Reply to: $username',
                        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
                      );
                    },
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: 'Cancel reply',
                  onPressed: _clearReplyTo,
                ),
              ],
            ),
          ),

        // Comment input
        if (isAuthenticated)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: theme.colorScheme.primary.withOpacity(0.2),
                child: Text(
                  authProvider.user?.displayName?.isNotEmpty == true
                      ? authProvider.user!.displayName![0].toUpperCase()
                      : '?',
                  style: TextStyle(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _commentController,
                  decoration: InputDecoration(
                    hintText: _replyToComment != null ? 'Write a reply...' : 'Add a comment...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: theme.colorScheme.surface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  maxLines: 3,
                  minLines: 1,
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: _isSubmitting
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : const Icon(Icons.send),
                onPressed: _isSubmitting ? null : _addComment,
                color: theme.colorScheme.primary,
              ),
            ],
          )
        else
          Card(
            color: theme.colorScheme.surface,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Sign in to comment',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      // Navigate to login
                    },
                    child: const Text('Sign In'),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 16),

        // Comments list
        StreamBuilder<List<Comment>>(
          stream: _interactionService.getPostComments(widget.eventId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Text(
                  'Error loading comments: ${snapshot.error}',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              );
            }

            final comments = snapshot.data ?? [];
            if (comments.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'No comments yet. Be the first to comment!',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                ),
              );
            }

            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: comments.length,
              separatorBuilder: (context, index) => const Divider(),
              itemBuilder: (context, index) {
                final comment = comments[index];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CommentTile(
                      comment: comment,
                      onReply: () => _setReplyTo(comment),
                      onEdit: currentUserId == comment.userId ? () => _editComment(comment) : null,
                      onDelete: currentUserId == comment.userId ? () => _deleteComment(comment) : null,
                    ),
                    // Replies
                    _RepliesList(
                      parentCommentId: comment.id,
                      onReply: (replyTo) => _setReplyTo(replyTo),
                      currentUserId: currentUserId,
                      onEditReply: _editComment,
                      onDeleteReply: _deleteComment,
                    ),
                  ],
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class _RepliesList extends StatelessWidget {
  final String parentCommentId;
  final void Function(Comment) onReply;
  final String? currentUserId;
  final void Function(Comment) onEditReply;
  final void Function(Comment) onDeleteReply;

  const _RepliesList({
    required this.parentCommentId,
    required this.onReply,
    required this.currentUserId,
    required this.onEditReply,
    required this.onDeleteReply,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Comment>>(
      stream: InteractionService().getCommentReplies(parentCommentId),
      builder: (context, snapshot) {
        final replies = snapshot.data ?? [];
        if (replies.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(left: 32, top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: replies.map((reply) => _CommentTile(
              comment: reply,
              onReply: () => onReply(reply),
              onEdit: currentUserId == reply.userId ? () => onEditReply(reply) : null,
              onDelete: currentUserId == reply.userId ? () => onDeleteReply(reply) : null,
            )).toList(),
          ),
        );
      },
    );
  }
}

class _CommentTile extends StatefulWidget {
  final Comment comment;
  final VoidCallback? onReply;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _CommentTile({
    required this.comment,
    this.onReply,
    this.onEdit,
    this.onDelete,
  });

  @override
  State<_CommentTile> createState() => _CommentTileState();
}

class _CommentTileState extends State<_CommentTile> {
  late Future<bool> _hasLikedFuture;
  bool _isLiking = false;

  @override
  void initState() {
    super.initState();
    final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
    final userId = authProvider.user?.uid;
    if (userId != null) {
      _hasLikedFuture = InteractionService().hasLikedComment(widget.comment.id, userId);
    } else {
      _hasLikedFuture = Future.value(false);
    }
  }

  Future<void> _toggleLike() async {
    final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
    final userId = authProvider.user?.uid;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to like comments')),
      );
      return;
    }
    setState(() => _isLiking = true);
    final hasLiked = await InteractionService().hasLikedComment(widget.comment.id, userId);
    if (hasLiked) {
      await InteractionService().unlikeComment(widget.comment.id, userId);
    } else {
      await InteractionService().likeComment(widget.comment.id, userId);
    }
    setState(() {
      _hasLikedFuture = InteractionService().hasLikedComment(widget.comment.id, userId);
      _isLiking = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
    final currentUserId = authProvider.user?.uid;
    final currentUserName = authProvider.user?.displayName;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: theme.colorScheme.primary.withOpacity(0.2),
            child: Icon(
              Icons.comment,
              size: 16,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: (widget.comment.userId == currentUserId && currentUserName != null && currentUserName.isNotEmpty)
                          ? Text(
                        currentUserName,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      )
                          : FutureBuilder<String>(
                        future: _getUserDisplayName(widget.comment.userId),
                        builder: (context, snapshot) {
                          final name = snapshot.data ?? '...';
                          return Text(
                            name,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      timeago.format(widget.comment.createdAt),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                    // Edit/Delete menu for comment owner
                    if (widget.comment.userId == currentUserId)
                      PopupMenuButton<String>(
                        icon: Icon(Icons.more_vert, size: 16),
                        onSelected: (value) {
                          if (value == 'edit' && widget.onEdit != null) {
                            widget.onEdit!();
                          } else if (value == 'delete' && widget.onDelete != null) {
                            widget.onDelete!();
                          }
                        },
                        itemBuilder: (context) => [
                          if (widget.onEdit != null)
                            const PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(Icons.edit, size: 16),
                                  SizedBox(width: 8),
                                  Text('Edit'),
                                ],
                              ),
                            ),
                          if (widget.onDelete != null)
                            const PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(Icons.delete, size: 16, color: Colors.red),
                                  SizedBox(width: 8),
                                  Text('Delete', style: TextStyle(color: Colors.red)),
                                ],
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  widget.comment.content,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    FutureBuilder<bool>(
                      future: _hasLikedFuture,
                      builder: (context, snapshot) {
                        final hasLiked = snapshot.data ?? false;
                        return StreamBuilder<int>(
                          stream: InteractionService().getCommentLikeCount(widget.comment.id),
                          builder: (context, likeSnapshot) {
                            final likeCount = likeSnapshot.data ?? 0;
                            return TextButton.icon(
                              icon: Icon(
                                hasLiked ? Icons.thumb_up : Icons.thumb_up_outlined,
                                size: 16,
                                color: hasLiked ? theme.colorScheme.primary : null,
                              ),
                              label: Text('Like${likeCount > 0 ? ' ($likeCount)' : ''}'),
                              onPressed: _isLiking ? null : _toggleLike,
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                textStyle: theme.textTheme.bodySmall,
                              ),
                            );
                          },
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    if (widget.onReply != null)
                      TextButton.icon(
                        icon: const Icon(Icons.reply, size: 16),
                        label: const Text('Reply'),
                        onPressed: widget.onReply,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          textStyle: theme.textTheme.bodySmall,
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
}

Future<String> _getUserDisplayName(String userId) async {
  // Fetch the user's display name from Firestore
  final doc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
  return doc.data()?['firstName'] ?? 'Anonymous';
}
