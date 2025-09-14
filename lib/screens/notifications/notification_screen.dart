import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:final_event/providers/auth_provider.dart';
import 'package:final_event/services/content_moderation_service.dart';
import 'package:final_event/utils/performance_monitor.dart';
import 'package:final_event/utils/memory_optimizer.dart';
import 'package:final_event/utils/safe_context.dart';
import 'package:final_event/widgets/common/app_drawer.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen>
    with MemoryOptimizedWidget<NotificationScreen> {
  final ContentModerationService _moderationService = ContentModerationService();
  String? _currentUserId;
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;
  bool _hasError = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    PerformanceMonitor().startOperation('notification_screen_init');
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _currentUserId = context.read<AuthProviderAuth>().user?.uid;
      PerformanceMonitor().endOperation('notification_screen_init');
      _loadNotifications();
    });
  }

  Future<void> _loadNotifications() async {
    if (_currentUserId == null || _currentUserId!.isEmpty) {
      setState(() {
        _isLoading = false;
        _hasError = true;
        _errorMessage = 'User ID not available';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _hasError = false;
      _errorMessage = null;
    });

    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: _currentUserId)
          .get();

      final notifications = querySnapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();

      // Sort by creation time (newest first)
      notifications.sort((a, b) {
        final aTime = a['createdAt'] as Timestamp?;
        final bTime = b['createdAt'] as Timestamp?;
        if (aTime == null && bTime == null) return 0;
        if (aTime == null) return 1;
        if (bTime == null) return -1;
        return bTime.compareTo(aTime);
      });

      setState(() {
        _notifications = notifications;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _hasError = true;
        _errorMessage = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    if (_currentUserId == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Notifications'),
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text('Notifications'),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadNotifications,
          ),
        ],
      ),
      body: _buildBody(theme),
    );
  }

  Widget _buildBody(ThemeData theme) {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              'Loading notifications...',
              style: TextStyle(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      );
    }

    if (_hasError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red[400],
            ),
            const SizedBox(height: 16),
            Text(
              'Error loading notifications',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.red[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'Unknown error',
              style: TextStyle(
                color: Colors.red[500],
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadNotifications,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_notifications.isEmpty) {
      return _buildEmptyState();
    }

    return RefreshIndicator(
      onRefresh: _loadNotifications,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _notifications.length,
        itemBuilder: (context, index) {
          final notification = _notifications[index];
          return _buildNotificationCard(notification, Theme.of(context));
        },
      ),
    );
  }

  Widget _buildNotificationCard(Map<String, dynamic> notification, ThemeData theme) {
    final type = notification['type'] as String? ?? '';
    final title = notification['title'] as String? ?? 'Notification';
    final message = notification['message'] as String? ?? '';
    final createdAt = notification['createdAt'] as Timestamp?;
    final read = notification['read'] as bool? ?? false;
    final priority = notification['priority'] as String? ?? 'normal';
    final data = notification['data'] as Map<String, dynamic>? ?? {};

    final Color cardColor = _getNotificationColor(type, priority);
    final IconData icon = _getNotificationIcon(type);
    final String timeAgo = _formatTimeAgo(createdAt);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: read ? 1 : 3,
      color: read ? theme.colorScheme.surface : cardColor.withValues(alpha: 0.1),
      child: InkWell(
        onTap: () => _handleNotificationTap(notification),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: cardColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  color: cardColor,
                  size: 20,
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
                          child: Text(
                            title,
                            style: TextStyle(
                              fontWeight: read ? FontWeight.normal : FontWeight.bold,
                              fontSize: 16,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                        if (!read)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      message,
                      style: TextStyle(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.access_time,
                          size: 12,
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          timeAgo,
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                          ),
                        ),
                        const Spacer(),
                        if (data['action'] != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: _getActionColor(data['action']).withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _getActionDisplayName(data['action']),
                              style: TextStyle(
                                fontSize: 10,
                                color: _getActionColor(data['action']),
                                fontWeight: FontWeight.w500,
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
        ),
      ),
    );
  }

  Color _getNotificationColor(String type, String priority) {
    switch (type) {
      case 'content_approved':
        return Colors.green;
      case 'content_warning':
        return Colors.orange;
      case 'content_removed':
        return Colors.red;
      case 'account_suspended':
        return Colors.red.shade700;
      case 'account_banned':
        return Colors.red.shade900;
      case 'content_reviewed':
        return Colors.blue;
      case 'verification_submitted':
        return Colors.blue;
      case 'verification_approved':
        return Colors.green;
      case 'verification_rejected':
        return Colors.red;
      case 'verification_updated':
        return Colors.orange;
      case 'verification_request_received':
        return Colors.purple;
      case 'subscription_purchased':
        return Colors.green;
      case 'subscription_activated':
        return Colors.green;
      case 'subscription_expired':
        return Colors.red;
      case 'trial_started':
        return Colors.blue;
      case 'trial_ending_soon':
        return Colors.orange;
      case 'payment_failed':
        return Colors.red;
      case 'subscription_cancelled':
        return Colors.red;
      case 'subscription_renewed':
        return Colors.green;
      case 'subscription_expiring_soon':
        return Colors.orange;
      case 'subscription_upgraded':
        return Colors.green;
      case 'subscription_downgraded':
        return Colors.orange;
      // Chat notifications
      case 'new_message':
      case 'message_mention':
        return Colors.blue;
      case 'added_to_chat':
      case 'removed_from_chat':
      case 'role_changed':
      case 'chat_invitation':
        return Colors.green;
      case 'chat_name_changed':
      case 'message_reaction':
        return Colors.purple;
      case 'chat_deleted':
        return Colors.red;
      default:
        switch (priority) {
          case 'critical':
            return Colors.red.shade900;
          case 'high':
            return Colors.red.shade700;
          case 'medium':
            return Colors.orange;
          default:
            return Colors.blue;
        }
    }
  }

  IconData _getNotificationIcon(String type) {
    switch (type) {
      case 'content_approved':
        return Icons.check_circle;
      case 'content_warning':
        return Icons.warning;
      case 'content_removed':
        return Icons.block;
      case 'account_suspended':
        return Icons.pause_circle;
      case 'account_banned':
        return Icons.cancel;
      case 'content_reviewed':
        return Icons.visibility;
      case 'verification_submitted':
        return Icons.upload_file;
      case 'verification_approved':
        return Icons.verified;
      case 'verification_rejected':
        return Icons.cancel;
      case 'verification_updated':
        return Icons.update;
      case 'verification_request_received':
        return Icons.person_add;
      case 'subscription_purchased':
        return Icons.payment;
      case 'subscription_activated':
        return Icons.check_circle;
      case 'subscription_expired':
        return Icons.access_time_filled;
      case 'trial_started':
        return Icons.timer;
      case 'trial_ending_soon':
        return Icons.warning;
      case 'payment_failed':
        return Icons.error;
      case 'subscription_cancelled':
        return Icons.cancel;
      case 'subscription_renewed':
        return Icons.refresh;
      case 'subscription_expiring_soon':
        return Icons.warning;
      case 'subscription_upgraded':
        return Icons.trending_up;
      case 'subscription_downgraded':
        return Icons.trending_down;
      // Chat notifications
      case 'new_message':
        return Icons.message;
      case 'message_mention':
        return Icons.alternate_email;
      case 'added_to_chat':
        return Icons.person_add;
      case 'removed_from_chat':
        return Icons.person_remove;
      case 'role_changed':
        return Icons.admin_panel_settings;
      case 'chat_invitation':
        return Icons.person_add;
      case 'chat_name_changed':
        return Icons.edit;
      case 'message_reaction':
        return Icons.thumb_up;
      case 'chat_deleted':
        return Icons.delete;
      default:
        return Icons.notifications;
    }
  }

  Color _getActionColor(String? action) {
    switch (action) {
      case 'warn':
        return Colors.orange;
      case 'suspend':
        return Colors.red.shade700;
      case 'ban':
        return Colors.red.shade900;
      case 'remove_content':
        return Colors.red;
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'updated':
        return Colors.orange;
      case 'purchased':
        return Colors.green;
      case 'activated':
        return Colors.green;
      case 'expired':
        return Colors.red;
      case 'cancelled':
        return Colors.red;
      case 'renewed':
        return Colors.green;
      case 'failed':
        return Colors.red;
      case 'expiring_soon':
        return Colors.orange;
      case 'upgraded':
        return Colors.green;
      case 'downgraded':
        return Colors.orange;
      // Chat actions
      case 'new_message':
        return Colors.blue;
      case 'mentioned':
        return Colors.blue;
      case 'added_to_chat':
        return Colors.green;
      case 'removed_from_chat':
        return Colors.red;
      case 'role_changed':
        return Colors.orange;
      case 'invited':
        return Colors.green;
      case 'name_changed':
        return Colors.purple;
      case 'reacted':
        return Colors.purple;
      case 'deleted':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getActionDisplayName(String? action) {
    switch (action) {
      case 'warn':
        return 'WARNED';
      case 'suspend':
        return 'SUSPENDED';
      case 'ban':
        return 'BANNED';
      case 'remove_content':
        return 'REMOVED';
      case 'approved':
        return 'APPROVED';
      case 'rejected':
        return 'REJECTED';
      case 'updated':
        return 'UPDATED';
      case 'purchased':
        return 'PURCHASED';
      case 'activated':
        return 'ACTIVATED';
      case 'expired':
        return 'EXPIRED';
      case 'cancelled':
        return 'CANCELLED';
      case 'renewed':
        return 'RENEWED';
      case 'failed':
        return 'FAILED';
      case 'expiring_soon':
        return 'EXPIRING SOON';
      case 'upgraded':
        return 'UPGRADED';
      case 'downgraded':
        return 'DOWNGRADED';
      // Chat actions
      case 'new_message':
        return 'VIEW MESSAGE';
      case 'mentioned':
        return 'VIEW MENTION';
      case 'added_to_chat':
        return 'VIEW CHAT';
      case 'removed_from_chat':
        return 'VIEW DETAILS';
      case 'role_changed':
        return 'VIEW CHAT';
      case 'invited':
        return 'JOIN CHAT';
      case 'name_changed':
        return 'VIEW CHAT';
      case 'reacted':
        return 'VIEW MESSAGE';
      case 'deleted':
        return 'VIEW DETAILS';
      default:
        return 'REVIEWED';
    }
  }

  String _formatTimeAgo(Timestamp? timestamp) {
    if (timestamp == null) return 'Unknown time';
    
    final now = DateTime.now();
    final time = timestamp.toDate();
    final difference = now.difference(time);

    if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays == 1 ? '' : 's'} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours == 1 ? '' : 's'} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes == 1 ? '' : 's'} ago';
    } else {
      return 'Just now';
    }
  }

  Future<void> _handleNotificationTap(Map<String, dynamic> notification) async {
    try {
      final notificationId = notification['id'] as String?;
      final read = notification['read'] as bool? ?? false;

      if (!read && notificationId != null) {
        await _moderationService.markNotificationAsRead(notificationId);
        
        // Update the local notification state to reflect the read status
        setState(() {
          final index = _notifications.indexWhere((n) => n['id'] == notificationId);
          if (index != -1) {
            _notifications[index]['read'] = true;
          }
        });
      }

      _showNotificationDetails(notification);
    } catch (e) {
      SafeContext.of(context).showSnackBar(
        SnackBar(
          content: Text('Error handling notification: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showNotificationDetails(Map<String, dynamic> notification) {
    final title = notification['title'] as String? ?? 'Notification';
    final message = notification['message'] as String? ?? '';
    final data = notification['data'] as Map<String, dynamic>? ?? {};
    final createdAt = notification['createdAt'] as Timestamp?;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message),
            if (data['notes'] != null) ...[
              const SizedBox(height: 16),
              const Text(
                'Moderator Notes:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(data['notes']),
            ],
            if (data['reason'] != null) ...[
              const SizedBox(height: 16),
              const Text(
                'Report Reason:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(data['reason']),
            ],
            if (createdAt != null) ...[
              const SizedBox(height: 16),
              const Text(
                'Date:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(_formatDateTime(createdAt.toDate())),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} at ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_none,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No notifications yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'You\'ll see notifications here when your content is reviewed or when there are important updates.',
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
} 