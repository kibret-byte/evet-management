import 'package:flutter/material.dart';
import 'package:final_event/models/event.dart';
import 'package:intl/intl.dart';

class EnhancedAdminEventCard extends StatelessWidget {
  final Event event;
  final VoidCallback? onView;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onToggleStatus;
  final bool showActions;

  const EnhancedAdminEventCard({
    super.key,
    required this.event,
    this.onView,
    this.onEdit,
    this.onDelete,
    this.onToggleStatus,
    this.showActions = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateFormat = DateFormat('MMM d, yyyy');
    final timeFormat = DateFormat('h:mm a');

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Event Image
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: Stack(
              children: [
                event.imageUrl != null && event.imageUrl!.isNotEmpty
                    ? Image.network(
                  event.imageUrl!,
                  height: 140,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 140,
                      width: double.infinity,
                      color: theme.colorScheme.surfaceVariant,
                      child: Icon(
                        Icons.image_not_supported,
                        size: 48,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    );
                  },
                )
                    : Container(
                  height: 140,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        theme.colorScheme.primary.withOpacity(0.1),
                        theme.colorScheme.primary.withOpacity(0.05),
                      ],
                    ),
                  ),
                  child: Icon(
                    Icons.event,
                    size: 48,
                    color: theme.colorScheme.primary,
                  ),
                ),
                // Status badge
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _getStatusColor(event.status),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      event.statusDisplayName.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
                // Featured badge
                if (event.isFeatured == true)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.amber,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Text(
                        'FEATURED',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Event Details
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title and Actions
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        event.title,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (showActions)
                      PopupMenuButton<String>(
                        icon: Icon(
                          Icons.more_vert,
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                        onSelected: (value) {
                          switch (value) {
                            case 'view':
                              onView?.call();
                              break;
                            case 'edit':
                              onEdit?.call();
                              break;
                            case 'toggle_status':
                              onToggleStatus?.call();
                              break;
                            case 'delete':
                              onDelete?.call();
                              break;
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'view',
                            child: ListTile(
                              leading: Icon(Icons.visibility),
                              title: Text('View Details'),
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                          // const PopupMenuItem(
                          //   value: 'edit',
                          //   child: ListTile(
                          //     leading: Icon(Icons.edit),
                          //     title: Text('Edit Event'),
                          //     contentPadding: EdgeInsets.zero,
                          //   ),
                          // ),
                          PopupMenuItem(
                            value: 'toggle_status',
                            child: ListTile(
                              leading: Icon(
                                _getToggleIcon(event.status),
                                color: _getToggleColor(event.status),
                              ),
                              title: Text(_getToggleText(event.status)),
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: ListTile(
                              leading: Icon(Icons.delete, color: Colors.red),
                              title: Text('Delete Event', style: TextStyle(color: Colors.red)),
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                // Event Info
                _buildInfoRow(
                  Icons.calendar_today,
                  '${dateFormat.format(event.startDate)} at ${timeFormat.format(event.startDate)}',
                  theme,
                ),
                const SizedBox(height: 8),
                _buildInfoRow(
                  Icons.location_on,
                  event.location,
                  theme,
                ),
                const SizedBox(height: 8),
                _buildInfoRow(
                  Icons.person,
                  event.organizerName,
                  theme,
                ),
                const SizedBox(height: 12),

                // Category and Price
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: theme.colorScheme.primary.withOpacity(0.3),
                        ),
                      ),
                      child: Text(
                        event.category,
                        style: TextStyle(
                          color: theme.colorScheme.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: event.isFree == true ? Colors.green.withOpacity(0.1) : Colors.blue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: event.isFree == true ? Colors.green : Colors.blue,
                        ),
                      ),
                      child: Text(
                        event.priceDisplay,
                        style: TextStyle(
                          color: event.isFree == true ? Colors.green : Colors.blue,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Event Stats
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatChip(
                      Icons.favorite,
                      event.likeCount?.toString() ?? '0',
                      Colors.red,
                      theme,
                    ),
                    _buildStatChip(
                      Icons.comment,
                      event.commentCount?.toString() ?? '0',
                      Colors.blue,
                      theme,
                    ),
                    _buildStatChip(
                      Icons.people,
                      event.maxAttendees?.toString() ?? '∞',
                      Colors.green,
                      theme,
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

  Widget _buildInfoRow(IconData icon, String text, ThemeData theme) {
    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: theme.colorScheme.onSurface.withOpacity(0.6),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.8),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildStatChip(IconData icon, String count, Color color, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            count,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(EventStatus status) {
    switch (status) {
      case EventStatus.upcoming:
        return Colors.green;
      case EventStatus.cancelled:
        return Colors.red;
      case EventStatus.completed:
        return Colors.blue;
      case EventStatus.deactivated:
        return Colors.grey;
    }
  }

  IconData _getToggleIcon(EventStatus status) {
    switch (status) {
      case EventStatus.upcoming:
        return Icons.pause_circle;

      case EventStatus.deactivated:
        return Icons.visibility;
      default:
        return Icons.play_circle;
    }
  }

  Color _getToggleColor(EventStatus status) {
    switch (status) {
      case EventStatus.upcoming:
        return Colors.orange;

      case EventStatus.deactivated:
        return Colors.blue;
      default:
        return Colors.green;
    }
  }

  String _getToggleText(EventStatus status) {
    switch (status) {
      case EventStatus.upcoming:
        return 'Deactivated';


      case EventStatus.deactivated:
        return 'Publish';
      default:
        return 'Publish';
    }
  }
}
// TODO Implement this library.
