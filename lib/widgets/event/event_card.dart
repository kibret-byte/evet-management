import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:final_event/models/event.dart';
import 'package:final_event/models/user_role.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import 'package:final_event/services/interaction_service.dart';
import 'package:final_event/widgets/common/subscription_dialog.dart';

class EventCard extends StatefulWidget {
  final Event event;
  final VoidCallback onTap;
  final bool showOwnerActions;
  final VoidCallback? onDelete;
  final VoidCallback? onCancel;

  const EventCard({
    super.key,
    required this.event,
    required this.onTap,
    this.showOwnerActions = false,
    this.onDelete,
    this.onCancel,
  });

  @override
  State<EventCard> createState() => _EventCardState();
}

class _EventCardState extends State<EventCard> {
  final InteractionService _interactionService = InteractionService();
  bool _isLiked = false;
  bool _isLoadingLike = false;

  @override
  void initState() {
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
    final dateFormat = DateFormat('MMM d, yyyy');
    final isUpcoming = widget.event.startDate.isAfter(DateTime.now());
    final isFeatured = widget.event.isFeatured ?? false;
    final authProvider = Provider.of<AuthProviderAuth>(context);
    final isOwner = widget.event.organizerId == authProvider.user?.uid;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
        border: isUpcoming
            ? Border.all(color: Color(0xFF1A237E), width: 2)
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: widget.onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image with overlay and action buttons
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                    child: widget.event.imageUrl != null
                        ? Image.network(
                      widget.event.imageUrl!,
                      fit: BoxFit.cover,
                      height: 180,
                      width: double.infinity,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          height: 180,
                          color: Color(0xFF1A237E).withOpacity(0.1),
                          child: Center(
                            child: Icon(
                              Icons.image_not_supported,
                              color: Color(0xFF1A237E),
                            ),
                          ),
                        );
                      },
                    )
                        : Container(
                      height: 180,
                      color: Color(0xFF1A237E).withOpacity(0.1),
                      child: Center(
                        child: Icon(
                          Icons.event,
                          size: 48,
                          color: Color(0xFF1A237E),
                        ),
                      ),
                    ),
                  ),
                  // Gradient overlay
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withOpacity(0.5),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Action buttons row
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Row(
                      children: [
                        // Owner action buttons
                        if (widget.showOwnerActions && isOwner) ...[
                          Material(
                            color: Colors.white,
                            shape: const CircleBorder(),
                            elevation: 2,
                            child: IconButton(
                              icon: Icon(Icons.edit, color: Color(0xFF1A237E)),
                              onPressed: () {
                                // Edit functionality handled in events_screen
                              },
                              tooltip: 'Edit',
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (widget.event.status != EventStatus.cancelled)
                            Material(
                              color: Colors.white,
                              shape: const CircleBorder(),
                              elevation: 2,
                              child: IconButton(
                                icon: Icon(Icons.cancel, color: Colors.orange),
                                onPressed: widget.onCancel,
                                tooltip: 'Cancel',
                              ),
                            ),
                          const SizedBox(width: 8),
                          Material(
                            color: Colors.white,
                            shape: const CircleBorder(),
                            elevation: 2,
                            child: IconButton(
                              icon: Icon(Icons.delete, color: Colors.red),
                              onPressed: widget.onDelete,
                              tooltip: 'Delete',
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        // Like button
                        Material(
                          color: Colors.white,
                          shape: const CircleBorder(),
                          elevation: 2,
                          child: IconButton(
                            icon: _isLoadingLike
                                ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFFD32F2F),
                              ),
                            )
                                : Icon(
                              _isLiked ? Icons.favorite : Icons.favorite_border,
                              color: _isLiked ? Color(0xFFD32F2F) : Color(0xFFD32F2F),
                            ),
                            onPressed: _isLoadingLike ? null : _toggleLike,
                            tooltip: 'Like',
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Title and date over image
                  Positioned(
                    left: 16,
                    bottom: 16,
                    right: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.event.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 22,
                            shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.calendar_today, color: Colors.white, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              dateFormat.format(widget.event.startDate),
                              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(width: 12),
                            Icon(Icons.location_on, color: Colors.white, size: 16),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                widget.event.location,
                                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Featured badge
                  if (isFeatured)
                    Positioned(
                      top: 16,
                      left: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Color(0xFFD32F2F),
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: Color(0xFFD32F2F).withOpacity(0.2),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: const Text(
                          'FEATURED',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ),
                    ),
                  // Status badge
                  if (widget.event.status == EventStatus.cancelled)
                    Positioned(
                      top: 16,
                      left: isFeatured ? 100 : 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.orange,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.orange.withOpacity(0.2),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: const Text(
                          'CANCELLED',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              // Card content
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Category chip and stats row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Chip(
                          label: Text(
                            widget.event.category,
                            style: const TextStyle(
                              color: Color(0xFF1A237E),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          backgroundColor: Color(0xFF1A237E).withOpacity(0.08),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        // Stats (likes and comments)
                        Row(
                          children: [
                            StreamBuilder<int>(
                              stream: _interactionService.getLikeCount(widget.event.id),
                              builder: (context, snapshot) {
                                final likeCount = snapshot.data ?? 0;
                                return Row(
                                  children: [
                                    Icon(Icons.favorite, color: Color(0xFFD32F2F), size: 16),
                                    const SizedBox(width: 4),
                                    Text(
                                      '$likeCount',
                                      style: TextStyle(
                                        color: Color(0xFF232946),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(width: 16),
                            StreamBuilder<int>(
                              stream: _interactionService.getCommentCount(widget.event.id),
                              builder: (context, snapshot) {
                                final commentCount = snapshot.data ?? 0;
                                return Row(
                                  children: [
                                    Icon(Icons.comment, color: Color(0xFF1A237E), size: 16),
                                    const SizedBox(width: 4),
                                    Text(
                                      '$commentCount',
                                      style: TextStyle(
                                        color: Color(0xFF232946),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Description
                    Text(
                      widget.event.description,
                      style: const TextStyle(color: Color(0xFF232946), fontSize: 15),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 10),
                    // Skills chips
                    if (widget.event.skills.isNotEmpty)
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: widget.event.skills.take(3).map((skill) {
                          return Chip(
                            label: Text(
                              skill,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF1A237E),
                              ),
                            ),
                            backgroundColor: Color(0xFF1A237E).withOpacity(0.12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            visualDensity: VisualDensity.compact,
                          );
                        }).toList(),
                      ),
                    const SizedBox(height: 12),
                    // Organizer info
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: Color(0xFF1A237E).withOpacity(0.2),
                          child: Text(
                            widget.event.organizerName.isNotEmpty
                                ? widget.event.organizerName[0].toUpperCase()
                                : '?',
                            style: const TextStyle(
                              color: Color(0xFF1A237E),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Organized by ${widget.event.organizerName}',
                            style: const TextStyle(
                              color: Color(0xFF232946),
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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

  void _showSubscriptionDialog(BuildContext context) {
    // Check if user is admin - admins have access to all features
    final userRole = Provider.of<AuthProviderAuth>(context, listen: false).userRole;
    if (userRole == UserRole.admin) {
      // Admin has access, no need to show subscription dialog
      return;
    }
    
    SubscriptionDialog.showForChat(context);
  }

  Future<String> _getUserDisplayName(String userId) async {
    // Fetch the user's display name from Firestore
    final doc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
    return doc.data()?['firstName'] ?? 'Anonymous';
  }
}
