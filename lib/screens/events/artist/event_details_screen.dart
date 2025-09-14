import 'package:flutter/material.dart';
import 'package:final_event/models/event.dart';
import 'package:final_event/config/app_routes.dart';
import 'package:final_event/config/theme.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import 'package:final_event/services/interaction_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:final_event/models/user_role.dart';

import '../../../widgets/event/collapsible_comment_section.dart';
import '../../../widgets/common/subscription_dialog.dart';
import '../../../widgets/common/report_content_dialog.dart';
import '../../../widgets/common/block_user_dialog.dart';
import '../../../models/content_moderation.dart';
import '../../../utils/safe_context.dart';

class EventDetailsScreen extends StatefulWidget {
  final Event event;

  const EventDetailsScreen({super.key, required this.event});

  @override
  State<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends State<EventDetailsScreen> {
  final InteractionService _interactionService = InteractionService();
  bool _isLiked = false;
  int _likeCount = 0;
  bool _isLoadingLike = false;

  @override
  void initState() {
    super.initState();
    _checkLikeStatus();
    _getLikeCount();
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

  Future<void> _getLikeCount() async {
    final count = await _interactionService.getLikeCountOnce(widget.event.id);
    if (mounted) {
      setState(() {
        _likeCount = count;
      });
    }
  }

  Future<void> _toggleLike() async {
    final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
    final userId = authProvider.user?.uid;

    if (userId == null) {
      SafeContext.safeShowSnackBar(context, 'Please sign in to like events');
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
          _likeCount--;
        });
      } else {
        await _interactionService.likeEvent(widget.event.id, userId);
        setState(() {
          _isLiked = true;
          _likeCount++;
        });
      }
    } catch (e) {
      SafeContext.safeShowSnackBar(context, 'Error: $e');
    } finally {
      setState(() {
        _isLoadingLike = false;
      });
    }
  }

  Future<String> _getOrganizerDisplayName(String organizerId) async {
    final doc = await FirebaseFirestore.instance.collection('users').doc(organizerId).get();
    return doc.data()?['displayName'] ?? 'Anonymous';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateFormat = DateFormat('MMM d, yyyy');
    final timeFormat = DateFormat('h:mm a');
    final isEventOwner = widget.event.organizerId == Provider.of<AuthProviderAuth>(context).user?.uid;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomScrollView(
        slivers: [
          // App bar with hero image and gradient overlay
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            backgroundColor: AppTheme.primaryColor,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'event-image-${widget.event.id}',
                    child: widget.event.imageUrl != null
                  ? Image.network(
                widget.event.imageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                                color: AppTheme.primaryColor.withOpacity(0.1),
                    child: Center(
                      child: Icon(
                        Icons.broken_image,
                        size: 64,
                                    color: AppTheme.primaryColor,
                      ),
                    ),
                  );
                },
              )
                  : Container(
                            color: AppTheme.primaryColor.withOpacity(0.1),
                child: Center(
                  child: Icon(
                    Icons.event,
                    size: 64,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ),
                  ),
                  // Gradient overlay
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Color(0xFF232946),
                        ],
                      ),
                    ),
                  ),
                  // Title, date, location over image
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 32,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.event.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 26,
                            shadows: [Shadow(color: Colors.black54, blurRadius: 6)],
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.calendar_today, color: Colors.white, size: 18),
                            const SizedBox(width: 6),
                            Text(
                              dateFormat.format(widget.event.startDate),
                              style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500),
                  ),
                            const SizedBox(width: 16),
                            Icon(Icons.location_on, color: Colors.white, size: 18),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                widget.event.location,
                                style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500),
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
            actions: [
              if (isEventOwner)
                IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () async {
                    final updated = await SafeContext.of(context).navigateToNamedAsync(
                      AppRoutes.editEventArtist,
                      arguments: widget.event,
                    );

                    if (updated == true) {
                      // Optionally refresh the event details if needed
                      setState(() {});
                    }
                  },
                ),
              if (!isEventOwner)
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert),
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
                    const PopupMenuItem(
                      value: 'report',
                      child: Row(
                        children: [
                          Icon(Icons.report, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Report Event'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'block',
                      child: Row(
                        children: [
                          Icon(Icons.block, color: Colors.orange),
                          SizedBox(width: 8),
                          Text('Block Organizer'),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),

          // Event details
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Basic Info Section
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                          Text('Basic Information', style: AppTheme.subtitleStyle),
                          const Divider(height: 24, thickness: 1.2),
                          Text(widget.event.title, style: AppTheme.titleStyle),
                          const SizedBox(height: 8),
                          // Category and Like Row
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              if (widget.event.category.isNotEmpty)
                                Row(
                                  children: [
                                    Icon(Icons.category, color: AppTheme.primaryColor, size: 20),
                                    const SizedBox(width: 8),
                                    Text(widget.event.category, style: AppTheme.bodyStyle),
                                  ],
                                ),
                              // Like button and count
                  Row(
                    children: [
                      IconButton(
                        icon: Icon(
                          _isLiked ? Icons.favorite : Icons.favorite_border,
                                      color: _isLiked ? AppTheme.accentColor : AppTheme.primaryColor,
                        ),
                        onPressed: _isLoadingLike ? null : _toggleLike,
                      ),
                                  StreamBuilder<int>(
                                    stream: InteractionService().getLikeCount(widget.event.id),
                                    builder: (context, snapshot) {
                                      final likeCount = snapshot.data ?? 0;
                                      return Text(
                                        '$likeCount',
                                        style: AppTheme.bodyStyle,
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                          if (widget.event.eventType != null && widget.event.eventType!.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(Icons.event_available, color: AppTheme.primaryColor, size: 20),
                                const SizedBox(width: 8),
                                Text(widget.event.eventType!, style: AppTheme.bodyStyle),
                              ],
                            ),
                          ],
                          if (widget.event.organizerName.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(Icons.person, color: AppTheme.primaryColor, size: 20),
                                const SizedBox(width: 8),
                                Text('Organized by ${widget.event.organizerName}', style: AppTheme.bodyStyle),
                              ],
                            ),
                          ],
                          const SizedBox(height: 16),
                          Text('Description', style: AppTheme.sectionTitleStyle),
                          const SizedBox(height: 8),
                          Text(widget.event.description, style: AppTheme.bodyStyle),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Date & Time Section
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Date & Time', style: AppTheme.subtitleStyle),
                          const Divider(height: 24, thickness: 1.2),
                          Row(
                            children: [
                              Icon(Icons.calendar_today, color: AppTheme.primaryColor, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                '${dateFormat.format(widget.event.startDate)} - ${dateFormat.format(widget.event.endDate)}',
                                style: AppTheme.bodyStyle,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(Icons.access_time, color: AppTheme.primaryColor, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                '${timeFormat.format(widget.event.startDate)} - ${timeFormat.format(widget.event.endDate)}',
                                style: AppTheme.bodyStyle,
                              ),
                            ],
                          ),
                          if (widget.event.registrationDeadline != null) ...[
                  const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(Icons.event_busy, color: AppTheme.primaryColor, size: 20),
                                const SizedBox(width: 8),
                                Text('Registration Deadline: ${dateFormat.format(widget.event.registrationDeadline!)}', style: AppTheme.bodyStyle),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Location Section
                  if (widget.event.location.isNotEmpty)
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Location', style: AppTheme.subtitleStyle),
                            const Divider(height: 24, thickness: 1.2),
                            Row(
                              children: [
                                Icon(Icons.location_on, color: AppTheme.primaryColor, size: 20),
                                const SizedBox(width: 8),
                                Expanded(child: Text(widget.event.location, style: AppTheme.bodyStyle)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (widget.event.location.isNotEmpty) const SizedBox(height: 16),

                  // Ticketing Section
                  if ((widget.event.isFree != null) || (widget.event.ticketPrice != null && widget.event.ticketPrice! > 0) || (widget.event.maxAttendees != null))
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Ticketing', style: AppTheme.subtitleStyle),
                            const Divider(height: 24, thickness: 1.2),
                            if (widget.event.isFree != null)
                              Row(
                                children: [
                                  Icon(Icons.confirmation_number, color: AppTheme.primaryColor, size: 20),
                                  const SizedBox(width: 8),
                                  Text(widget.event.isFree! ? 'Free Event' : 'Paid Event', style: AppTheme.bodyStyle),
                                ],
                              ),
                            if (widget.event.ticketPrice != null && widget.event.ticketPrice! > 0) ...[
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                    child: Text(
                                      '€',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.primaryColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text('Price: €${widget.event.ticketPrice!.toStringAsFixed(2)}', style: AppTheme.bodyStyle),
                                ],
                              ),
                            ],
                            if (widget.event.maxAttendees != null && widget.event.maxAttendees! > 0) ...[
                    const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(Icons.people, color: AppTheme.primaryColor, size: 20),
                                  const SizedBox(width: 8),
                                  Text('Max Attendees: ${widget.event.maxAttendees}', style: AppTheme.bodyStyle),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  if ((widget.event.isFree != null) || (widget.event.ticketPrice != null && widget.event.ticketPrice! > 0) || (widget.event.maxAttendees != null)) const SizedBox(height: 16),

                  // Contact Section
                  if ((widget.event.contactInfo != null && widget.event.contactInfo!.isNotEmpty) || (widget.event.organizerWebsite != null && widget.event.organizerWebsite!.isNotEmpty))
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Contact', style: AppTheme.subtitleStyle),
                            const Divider(height: 24, thickness: 1.2),
                            if (widget.event.contactInfo != null && widget.event.contactInfo!.isNotEmpty)
                              Row(
                                children: [
                                  Icon(Icons.contact_mail, color: AppTheme.primaryColor, size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(widget.event.contactInfo!, style: AppTheme.bodyStyle)),
                                ],
                              ),
                            if (widget.event.organizerWebsite != null && widget.event.organizerWebsite!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(Icons.link, color: AppTheme.primaryColor, size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(widget.event.organizerWebsite!, style: AppTheme.bodyStyle)),
                                ],
                              ),
                            ],
                ],
              ),
            ),
          ),
                  if ((widget.event.contactInfo != null && widget.event.contactInfo!.isNotEmpty) || (widget.event.organizerWebsite != null && widget.event.organizerWebsite!.isNotEmpty)) const SizedBox(height: 16),

                  // Restrictions Section
                  if ((widget.event.minAge != null && widget.event.minAge! > 0) || (widget.event.maxAge != null && widget.event.maxAge! > 0))
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Restrictions', style: AppTheme.subtitleStyle),
                            const Divider(height: 24, thickness: 1.2),
                            Row(
                              children: [
                                Icon(Icons.cake, color: AppTheme.primaryColor, size: 20),
                                const SizedBox(width: 8),
                                Text('Age Range: ${widget.event.minAge ?? 0} - ${widget.event.maxAge ?? "No limit"}', style: AppTheme.bodyStyle),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  if ((widget.event.minAge != null && widget.event.minAge! > 0) || (widget.event.maxAge != null && widget.event.maxAge! > 0)) const SizedBox(height: 16),

                  // Tags Section
                  if (widget.event.tags != null && widget.event.tags!.isNotEmpty)
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Tags', style: AppTheme.subtitleStyle),
                            const Divider(height: 24, thickness: 1.2),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: widget.event.tags!.map((tag) => Chip(
                                label: Text(tag),
                                backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
                                labelStyle: TextStyle(color: AppTheme.primaryColor),
                              )).toList(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (widget.event.tags != null && widget.event.tags!.isNotEmpty) const SizedBox(height: 16),

                  // Required Skills Section
                  if (widget.event.skills.isNotEmpty)
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Performances', style: AppTheme.subtitleStyle),
                            const Divider(height: 24, thickness: 1.2),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: widget.event.skills.map((skill) => Chip(
                                label: Text(skill),
                                backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
                                labelStyle: TextStyle(color: AppTheme.primaryColor),
                              )).toList(),
                ),
            ],
          ),
        ),
      ),
                  if (widget.event.skills.isNotEmpty) const SizedBox(height: 16),

                  // Program Section
                  if (widget.event.programs != null && widget.event.programs!.isNotEmpty)
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Event Program', style: AppTheme.subtitleStyle),
                            const Divider(height: 24, thickness: 1.2),
                            ...widget.event.programs!.map((program) {
                              final date = program['date'] != null ? _parseDateTime(program['date']) ?? widget.event.startDate : widget.event.startDate;
                              final hour = program['hour'] ?? 0;
                              final minute = program['minute'] ?? 0;
                              final title = program['title'] ?? '';
                              final time = TimeOfDay(hour: hour, minute: minute);
                              final dateStr = DateFormat('MMM d, yyyy').format(date);
                              final timeStr = time.format(context);
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: AppTheme.primaryColor.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '$dateStr | $timeStr',
                                        style: TextStyle(
                                          color: AppTheme.primaryColor,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        title,
                                        style: AppTheme.bodyStyle,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ],
                        ),
                      ),
                    ),
                  if (widget.event.programs != null && widget.event.programs!.isNotEmpty) const SizedBox(height: 16),

                  // Comments Section
                  CollapsibleCommentSection(eventId: widget.event.id),
                ],
              ),
            ),
          ),
        ],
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

  /// Safely parse DateTime from various formats
  DateTime? _parseDateTime(dynamic date) {
    if (date == null) return null;
    if (date is DateTime) return date;
    if (date is String) {
      try {
        return DateTime.parse(date);
      } catch (e) {
        debugPrint('Error parsing date: $date - $e');
        return null;
      }
    }
    return null;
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
