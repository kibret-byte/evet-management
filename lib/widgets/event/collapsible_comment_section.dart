import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';

import 'package:final_event/models/comment.dart';
import 'package:final_event/services/interaction_service.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../common/report_content_dialog.dart';
import '../common/block_user_dialog.dart';
import '../../models/content_moderation.dart';
import '../../services/content_moderation_service.dart';
import '../../utils/safe_context.dart';

import '../../providers/auth_provider.dart';

class CollapsibleCommentSection extends StatefulWidget {
  final String eventId;

  const CollapsibleCommentSection({
    super.key,
    required this.eventId,
  });

  @override
  State<CollapsibleCommentSection> createState() => _CollapsibleCommentSectionState();
}

class _CollapsibleCommentSectionState extends State<CollapsibleCommentSection> {
  final _commentController = TextEditingController();
  final _interactionService = InteractionService();
  bool _isSubmitting = false;
  Comment? _replyToComment;
  final Map<String, bool> _expandedReplies = {};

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
      // Auto-expand the parent comment's replies
      _expandedReplies[comment.id] = true;
    });
    FocusScope.of(context).requestFocus(FocusNode());
  }

  void _clearReplyTo() {
    setState(() {
      _replyToComment = null;
    });
  }

  void _toggleReplies(String commentId) {
    setState(() {
      _expandedReplies[commentId] = !(_expandedReplies[commentId] ?? false);
    });
  }

  Future<void> _deleteComment(Comment comment) async {
    final theme = Theme.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.dialogBackgroundColor,
        title: Text('Delete Comment', style: theme.textTheme.headlineSmall),
        content: Text(
          'Are you sure you want to delete this comment?',
          style: theme.textTheme.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: TextStyle(color: theme.colorScheme.primary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
            ),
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
    final theme = Theme.of(context);
    final controller = TextEditingController(text: comment.content);
    final newContent = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.dialogBackgroundColor,
        title: Text('Edit Comment', style: theme.textTheme.headlineSmall),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: 'Edit your comment...',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: theme.dividerColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: theme.colorScheme.primary),
            ),
          ),
          maxLines: 3,
          autofocus: true,
          style: theme.textTheme.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: theme.colorScheme.primary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,
            ),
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

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: theme.cardColor,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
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
                      color: theme.colorScheme.primary,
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
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          );
                        },
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: theme.colorScheme.primary),
                      tooltip: 'Cancel reply',
                      onPressed: _clearReplyTo,
                    ),
                  ],
                ),
              ),

            // Comment input
            if (isAuthenticated)
              Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: theme.dividerColor),
                ),
                child: Column(
                  children: [
                    TextField(
                      controller: _commentController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: _replyToComment != null ? 'Write a reply...' : 'Share your thoughts about this event...',
                        hintStyle: TextStyle(color: theme.hintColor),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.all(16),
                      ),
                      style: theme.textTheme.bodyMedium,
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface.withOpacity(0.5),
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(12),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Be respectful and constructive',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.hintColor,
                            ),
                          ),
                          ElevatedButton(
                            onPressed: _isSubmitting ? null : _addComment,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.colorScheme.primary,
                              foregroundColor: theme.colorScheme.onPrimary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            ),
                            child: _isSubmitting
                                ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: theme.colorScheme.onPrimary,
                              ),
                            )
                                : const Text('Post'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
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
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: theme.colorScheme.onPrimary,
                        ),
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
                  return Center(
                    child: CircularProgressIndicator(color: theme.colorScheme.primary),
                  );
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
                      child: Column(
                        children: [
                          Icon(
                            Icons.comment_outlined,
                            size: 48,
                            color: theme.disabledColor,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'No comments yet',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: theme.disabledColor,
                            ),
                          ),
                          Text(
                            'Be the first to share your thoughts!',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.disabledColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: comments.length,
                  separatorBuilder: (context, index) => Divider(color: theme.dividerColor),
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
                          theme: theme,
                        ),
                        // Collapsible replies section
                        _CollapsibleRepliesList(
                          parentCommentId: comment.id,
                          isExpanded: _expandedReplies[comment.id] ?? false,
                          onToggleExpanded: () => _toggleReplies(comment.id),
                          onReply: (replyTo) => _setReplyTo(replyTo),
                          currentUserId: currentUserId,
                          onEditReply: _editComment,
                          onDeleteReply: _deleteComment,
                          theme: theme,
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<String> _getUserDisplayName(String userId) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
      return doc.data()?['firstName'] ?? 'Anonymous';
    } catch (e) {
      return 'Anonymous';
    }
  }
}

class _CollapsibleRepliesList extends StatelessWidget {
  final String parentCommentId;
  final bool isExpanded;
  final VoidCallback onToggleExpanded;
  final void Function(Comment) onReply;
  final String? currentUserId;
  final void Function(Comment) onEditReply;
  final void Function(Comment) onDeleteReply;
  final ThemeData theme;

  const _CollapsibleRepliesList({
    required this.parentCommentId,
    required this.isExpanded,
    required this.onToggleExpanded,
    required this.onReply,
    required this.currentUserId,
    required this.onEditReply,
    required this.onDeleteReply,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Comment>>(
      stream: InteractionService().getCommentReplies(parentCommentId),
      builder: (context, snapshot) {
        final replies = snapshot.data ?? [];
        if (replies.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(left: 32, top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Toggle button for replies
              TextButton.icon(
                onPressed: onToggleExpanded,
                icon: Icon(
                  isExpanded ? Icons.expand_less : Icons.expand_more,
                  color: theme.colorScheme.primary,
                  size: 20,
                ),
                label: Text(
                  '${replies.length} ${replies.length == 1 ? 'reply' : 'replies'}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                ),
              ),
              // Collapsible replies
              if (isExpanded)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  child: Column(
                    children: replies.map((reply) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _CommentTile(
                        comment: reply,
                        onReply: () => onReply(reply),
                        onEdit: currentUserId == reply.userId ? () => onEditReply(reply) : null,
                        onDelete: currentUserId == reply.userId ? () => onDeleteReply(reply) : null,
                        theme: theme,
                        isReply: true,
                      ),
                    )).toList(),
                  ),
                ),
            ],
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
  final ThemeData theme;
  final bool isReply;

  const _CommentTile({
    required this.comment,
    this.onReply,
    this.onEdit,
    this.onDelete,
    required this.theme,
    this.isReply = false,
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
    final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
    final currentUserId = authProvider.user?.uid;
    final currentUserName = authProvider.user?.displayName;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: widget.isReply
            ? widget.theme.colorScheme.surface.withOpacity(0.5)
            : widget.theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: widget.isReply
            ? Border.all(color: widget.theme.dividerColor.withOpacity(0.5))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: widget.isReply ? 14 : 16,
                backgroundColor: widget.theme.colorScheme.primary.withOpacity(0.1),
                child: Icon(
                  Icons.person,
                  size: widget.isReply ? 16 : 20,
                  color: widget.theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    (widget.comment.userId == currentUserId && currentUserName != null && currentUserName.isNotEmpty)
                        ? Text(
                      currentUserName,
                      style: widget.theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: widget.isReply ? 13 : 14,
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
                          style: widget.theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: widget.isReply ? 13 : 14,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        );
                      },
                    ),
                    Text(
                      timeago.format(widget.comment.createdAt),
                      style: widget.theme.textTheme.bodySmall?.copyWith(
                        color: widget.theme.colorScheme.onSurface.withOpacity(0.6),
                        fontSize: widget.isReply ? 10 : 11,
                      ),
                    ),
                  ],
                ),
              ),
              // Edit/Delete menu for comment owner
              if (widget.comment.userId == currentUserId)
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert, size: 16, color: widget.theme.colorScheme.onSurface.withOpacity(0.6)),
                  onSelected: (value) {
                    if (value == 'edit' && widget.onEdit != null) {
                      widget.onEdit!();
                    } else if (value == 'delete' && widget.onDelete != null) {
                      widget.onDelete!();
                    }
                  },
                  itemBuilder: (context) => [
                    if (widget.onEdit != null)
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit, size: 16, color: widget.theme.colorScheme.primary),
                            const SizedBox(width: 8),
                            const Text('Edit'),
                          ],
                        ),
                      ),
                    if (widget.onDelete != null)
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete, size: 16, color: widget.theme.colorScheme.error),
                            const SizedBox(width: 8),
                            Text('Delete', style: TextStyle(color: widget.theme.colorScheme.error)),
                          ],
                        ),
                      ),
                  ],
                ),
              // Report/Block menu for non-owners
              if (widget.comment.userId != currentUserId)
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert, size: 16, color: widget.theme.colorScheme.onSurface.withOpacity(0.6)),
                  onSelected: (value) {
                    switch (value) {
                      case 'report':
                        _showReportDialog(context);
                        break;
                      case 'block':
                        _showBlockDialog(context);
                        break;
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'report',
                      child: Row(
                        children: [
                          Icon(Icons.report, size: 16, color: Colors.red),
                          const SizedBox(width: 8),
                          const Text('Report Comment'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'block',
                      child: Row(
                        children: [
                          Icon(Icons.block, size: 16, color: Colors.orange),
                          const SizedBox(width: 8),
                          const Text('Block User'),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            widget.comment.content,
            style: widget.theme.textTheme.bodyMedium?.copyWith(
              fontSize: widget.isReply ? 13 : 14,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 8),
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
                          color: hasLiked ? widget.theme.colorScheme.primary : widget.theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                        label: Text(
                          'Like${likeCount > 0 ? ' ($likeCount)' : ''}',
                          style: widget.theme.textTheme.bodySmall?.copyWith(
                            color: hasLiked ? widget.theme.colorScheme.primary : widget.theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                        onPressed: _isLiking ? null : _toggleLike,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      );
                    },
                  );
                },
              ),
              const SizedBox(width: 8),
              if (widget.onReply != null)
                TextButton.icon(
                  icon: Icon(Icons.reply, size: 16, color: widget.theme.colorScheme.primary),
                  label: Text(
                    'Reply',
                    style: widget.theme.textTheme.bodySmall?.copyWith(
                      color: widget.theme.colorScheme.primary,
                    ),
                  ),
                  onPressed: widget.onReply,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<String> _getUserDisplayName(String userId) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
      return doc.data()?['firstName'] ?? 'Anonymous';
    } catch (e) {
      return 'Anonymous';
    }
  }

  void _showReportDialog(BuildContext context) {
    final currentUserId = context.read<AuthProviderAuth>().user?.uid;
    if (currentUserId == null) return;

    SafeContext.safeShowDialog(
      context,
      (context) => ReportContentDialog(
        contentId: widget.comment.id,
        contentType: ContentType.comment,
        contentOwnerId: widget.comment.userId,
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
        blockedUserId: widget.comment.userId,
        blockedUserName: 'User ${widget.comment.userId.substring(0, 8)}...',
      ),
    );
  }
}
