import 'package:flutter/material.dart';
import 'package:final_event/models/event.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:final_event/models/user_role.dart';
import '../../providers/SimpleSubscriptionProvider.dart';
import '../../providers/auth_provider.dart';
import 'package:final_event/services/interaction_service.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../config/app_routes.dart';
import '../../models/chat.dart';
import '../../screens/simple_subscription_screen.dart';
import '../../services/chat_service.dart';
import '../common/report_content_dialog.dart';
import '../common/block_user_dialog.dart';
import '../../models/content_moderation.dart';
import '../../services/content_moderation_service.dart';
import '../../utils/safe_context.dart';

class EnhancedEventCard extends StatefulWidget {
  final Event event;
  final VoidCallback onTap;
  final bool showOwnerActions;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onCancel;

  const EnhancedEventCard({
    super.key,
    required this.event,
    required this.onTap,
    this.showOwnerActions = false,
    this.onEdit,
    this.onDelete,
    this.onCancel,
  });

  @override
  State<EnhancedEventCard> createState() => _EnhancedEventCardState();
}

class _EnhancedEventCardState extends State<EnhancedEventCard> {
  final InteractionService _interactionService = InteractionService();
  bool _isLiked = false;
  bool _isLoadingLike = false;
  bool _isConnecting = false;

  var currentUserId;

  @override
  void initState() {
    currentUserId = context.read<AuthProviderAuth>().user?.uid;
    super.initState();
    _checkLikeStatus();
  }

  Future<void> _checkLikeStatus() async {
    final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
    final userId = authProvider.user?.uid;

    if (userId != null) {
      final isLiked = await _interactionService.hasLikedEvent(widget.event.id, userId);
      if (mounted) {
        setState(() {
          _isLiked = isLiked;
        });
      }
    }
  }

  Future<void> _toggleLike() async {
    final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
    final userId = authProvider.user?.uid;

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to like events')),
      );
      return;
    }

    setState(() {
      _isLoadingLike = true;
    });

    try {
      if (_isLiked) {
        await _interactionService.unlikeEvent(widget.event.id, userId);
        setState(() {
          _isLiked = false;
        });
      } else {
        await _interactionService.likeEvent(widget.event.id, userId);
        setState(() {
          _isLiked = true;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      setState(() {
        _isLoadingLike = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateFormat = DateFormat('MMM d, yyyy');
    final timeFormat = DateFormat('h:mm a');
    final isUpcoming = widget.event.startDate.isAfter(DateTime.now());
    final isFeatured = widget.event.isFeatured ?? false;
    final authProvider = Provider.of<AuthProviderAuth>(context);
    final isOwner = widget.event.organizerId == authProvider.user?.uid;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 8),
            spreadRadius: 0,
          ),
        ],
        border: isUpcoming
            ? Border.all(color: theme.colorScheme.primary, width: 2)
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: widget.onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Enhanced image section with better overlay
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                    child: widget.event.imageUrl != null
                        ? CachedNetworkImage(
                      imageUrl: widget.event.imageUrl!,
                      fit: BoxFit.cover,
                      height: 200,
                      width: double.infinity,
                      memCacheWidth: 400,
                      memCacheHeight: 200,
                      fadeInDuration: const Duration(milliseconds: 200),
                      fadeOutDuration: const Duration(milliseconds: 200),
                      placeholder: (context, url) => Container(
                        height: 200,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              theme.colorScheme.primary.withOpacity(0.1),
                              theme.colorScheme.primary.withOpacity(0.05),
                            ],
                          ),
                        ),
                        child: Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                      errorWidget: (context, url, error) {
                        return Container(
                          height: 200,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                theme.colorScheme.primary.withOpacity(0.1),
                                theme.colorScheme.primary.withOpacity(0.05),
                              ],
                            ),
                          ),
                          child: Center(
                            child: Icon(
                              Icons.image_not_supported,
                              color: theme.colorScheme.primary,
                              size: 48,
                            ),
                          ),
                        );
                      },
                    )
                        : Container(
                      height: 200,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            theme.colorScheme.primary.withOpacity(0.1),
                            theme.colorScheme.primary.withOpacity(0.05),
                          ],
                        ),
                      ),
                      child: Center(
                        child: Icon(
                          Icons.event,
                          size: 64,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                  // Enhanced gradient overlay
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withOpacity(0.7),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Action buttons with better positioning
                  Positioned(
                    top: 16,
                    right: 16,
                    child: Row(
                      children: [
                        // Owner action buttons
                        if (widget.showOwnerActions && isOwner) ...[
                          _ActionButton(
                            icon: Icons.edit,
                            color: theme.colorScheme.primary,
                            onPressed: widget.onEdit,
                            tooltip: 'Edit Event',
                          ),
                          const SizedBox(width: 8),
                          if (widget.event.status != EventStatus.cancelled)
                            _ActionButton(
                              icon: Icons.cancel,
                              color: Colors.orange,
                              onPressed: widget.onCancel,
                              tooltip: 'Cancel Event',
                            ),
                          const SizedBox(width: 8),
                          _ActionButton(
                            icon: Icons.delete,
                            color: theme.colorScheme.error,
                            onPressed: widget.onDelete,
                            tooltip: 'Delete Event',
                          ),
                          const SizedBox(width: 8),
                        ],
                        // Like button
                        _ActionButton(
                          icon: _isLiked ? Icons.favorite : Icons.favorite_border,
                          color: theme.colorScheme.error,
                          onPressed: _isLoadingLike ? null : _toggleLike,
                          tooltip: 'Like Event',
                          isLoading: _isLoadingLike,
                        ),
                        // Content moderation buttons for non-owners
                        if (!isOwner) ...[
                          const SizedBox(width: 8),
                          _ActionButton(
                            icon: Icons.report,
                            color: Colors.red,
                            onPressed: () => _showReportDialog(context),
                            tooltip: 'Report Event',
                          ),
                          const SizedBox(width: 8),
                          _ActionButton(
                            icon: Icons.block,
                            color: Colors.orange,
                            onPressed: () => _showBlockDialog(context),
                            tooltip: 'Block Organizer',
                          ),
                        ],
                      ],
                    ),
                  ),
                  // Enhanced title and info overlay
                  Positioned(
                    left: 20,
                    bottom: 20,
                    right: 20,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.event.title,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            shadows: [
                              const Shadow(
                                color: Colors.black54,
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        // Enhanced date and location row
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.3),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.calendar_today, color: Colors.white, size: 16),
                                  const SizedBox(width: 4),
                                  Text(
                                    dateFormat.format(widget.event.startDate),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.3),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.access_time, color: Colors.white, size: 16),
                                  const SizedBox(width: 4),
                                  Text(
                                    timeFormat.format(widget.event.startDate),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.location_on, color: Colors.white, size: 16),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  widget.event.location,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Enhanced badges
                  Positioned(
                    top: 16,
                    left: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isFeatured)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.error,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: theme.colorScheme.error.withOpacity(0.3),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: Text(
                              'FEATURED',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                        if (isFeatured) const SizedBox(height: 8),
                        if (widget.event.status != EventStatus.upcoming)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: _getStatusColor(widget.event.status, theme),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: _getStatusColor(widget.event.status, theme).withOpacity(0.3),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: Text(
                              widget.event.statusDisplayName.toUpperCase(),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              // Enhanced card content
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Enhanced header row with price
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  widget.event.category,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                widget.event.priceDisplay,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Enhanced stats
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            StreamBuilder<int>(
                              stream: _interactionService.getLikeCount(widget.event.id),
                              builder: (context, snapshot) {
                                final likeCount = snapshot.data ?? 0;
                                return _StatChip(
                                  icon: Icons.favorite,
                                  count: likeCount,
                                  color: theme.colorScheme.error,
                                  theme: theme,
                                );
                              },
                            ),
                            const SizedBox(height: 4),
                            StreamBuilder<int>(
                              stream: _interactionService.getCommentCount(widget.event.id),
                              builder: (context, snapshot) {
                                final commentCount = snapshot.data ?? 0;
                                return _StatChip(
                                  icon: Icons.comment,
                                  count: commentCount,
                                  color: theme.colorScheme.primary,
                                  theme: theme,
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Enhanced description
                    Text(
                      widget.event.description,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        height: 1.4,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 16),
                    // Enhanced skills section
                    if (widget.event.skills.isNotEmpty) ...[
                      Text(
                        'Performances',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: widget.event.skills.take(4).map((skill) {
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: theme.colorScheme.primary.withOpacity(0.3),
                              ),
                            ),
                            child: Text(
                              skill,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      if (widget.event.skills.length > 4)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            '+${widget.event.skills.length - 4} more skills',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),
                    ],
                    // Enhanced organizer info
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                          child: Text(
                            widget.event.organizerName.isNotEmpty
                                ? widget.event.organizerName[0].toUpperCase()
                                : '?',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.event.organizerName,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                'Event Organizer',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (currentUserId != widget.event.organizerId)
                          ElevatedButton(
                            onPressed: _isConnecting ? null : () => _connectWithUser(widget.event.organizerId),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.primaryColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(25),
                              ),
                            ),
                            child: _isConnecting
                                ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                                : const Text(
                              'Chat',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        // Additional event info
                        if (widget.event.maxAttendees != null && widget.event.maxAttendees! > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.secondary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.people,
                                  size: 16,
                                  color: theme.colorScheme.secondary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${widget.event.maxAttendees}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.secondary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(EventStatus status, ThemeData theme) {
    switch (status) {
      case EventStatus.upcoming:
        return Colors.green;
      case EventStatus.cancelled:
        return theme.colorScheme.error;
      case EventStatus.completed:
        return Colors.blue;
      case EventStatus.deactivated:
        return Colors.grey;
    }
  }

  Future<void> _connectWithUser(String organizerId) async {
    final ChatService chatService = ChatService();

    if (currentUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to chat with organizers')),
      );
      return;
    }

    setState(() => _isConnecting = true);

    try {
      // Check if user is admin first
      final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
      final userRole = authProvider.userRole;
      
      if (userRole == UserRole.admin) {
        // Admin has direct access to chat
        // Proceed with chat creation
      } else {
        // Check subscription status using SimpleSubscriptionProvider for non-admin users
        final subscriptionProvider = context.read<SimpleSubscriptionProvider>();

        // Initialize if not already done
        final userRoleStr = userRole?.value ?? 'client';

        if (!subscriptionProvider.hasActiveSubscription && subscriptionProvider.error == null) {
          await subscriptionProvider.initialize(currentUserId, userRoleStr);
        }

        final hasValidSubscription = subscriptionProvider.hasActiveSubscription;

        if (!hasValidSubscription) {
          if (mounted) {
            // Show subscription dialog or navigate to subscription screen
            _showSubscriptionRequiredDialog();
          }
          return;
        }
      }

      // Proceed with chat creation if subscription is active
      final userChats = await chatService.getUserChats(currentUserId).first;
      final existingChat = userChats.firstWhere(
            (chat) =>
        chat.type == ChatType.direct &&
            chat.participants.length == 2 &&
            chat.participants.contains(organizerId) &&
            chat.participants.contains(currentUserId),
        orElse: () => Chat(
          id: '',
          name: '',
          type: ChatType.direct,
          participants: [],
          createdBy: '',
          createdAt: DateTime.now(),
        ),
      );

      if (existingChat.id.isNotEmpty) {
        if (mounted) {
          Navigator.pushNamed(
            context,
            AppRoutes.chatRoom,
            arguments: existingChat,
          );
        }
      } else {
        final chat = await chatService.createChat(
          name: widget.event.organizerName,
          type: ChatType.direct,
          participants: [currentUserId, organizerId],
          createdBy: currentUserId,
        );

        if (mounted) {
          Navigator.pushNamed(
            context,
            AppRoutes.chatRoom,
            arguments: chat,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error connecting with user: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isConnecting = false);
      }
    }
  }

  void _showSubscriptionRequiredDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.chat, color: Theme.of(context).primaryColor),
            const SizedBox(width: 8),
            const Text('Chat Feature Locked'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'You need a premium subscription to chat with event organizers.',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.star, color: Theme.of(context).primaryColor, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        'Premium Benefits:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text('• Unlimited chat conversations', style: TextStyle(fontSize: 14)),
                  const Text('• Connect with event organizers', style: TextStyle(fontSize: 14)),
                  const Text('• Group chats and broadcasts', style: TextStyle(fontSize: 14)),
                  const Text('• Priority support', style: TextStyle(fontSize: 14)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Maybe Later'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              _navigateToSubscription();
            },
            icon: const Icon(Icons.star, size: 18),
            label: const Text('Subscribe Now'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToSubscription() {
    final authProvider = context.read<AuthProviderAuth>();
    final userId = authProvider.user?.uid ?? '';
    final userRole = authProvider.userRole?.value ?? 'client';

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SimpleSubscriptionScreen(
          userId: userId,
          userRole: userRole,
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
        contentId: widget.event.id,
        contentType: ContentType.event,
        contentOwnerId: widget.event.organizerId,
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
        blockedUserId: widget.event.organizerId,
        blockedUserName: widget.event.organizerName,
      ),
    );
  }
}

// Action button widget
class _ActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;
  final String tooltip;
  final bool isLoading;

  const _ActionButton({
    required this.icon,
    required this.color,
    this.onPressed,
    required this.tooltip,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: IconButton(
        icon: isLoading
            ? SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: color,
          ),
        )
            : Icon(icon, color: color, size: 20),
        onPressed: isLoading ? null : onPressed,
        tooltip: tooltip,
        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
      ),
    );
  }
}

// Stat chip widget
class _StatChip extends StatelessWidget {
  final IconData icon;
  final int count;
  final Color color;
  final ThemeData theme;

  const _StatChip({
    required this.icon,
    required this.count,
    required this.color,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 4),
          Text(
            count.toString(),
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
