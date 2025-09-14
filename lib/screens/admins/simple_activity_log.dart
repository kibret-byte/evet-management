import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../widgets/common/app_drawer.dart';

class SimpleActivityLogScreen extends StatefulWidget {
  const SimpleActivityLogScreen({super.key});

  @override
  State<SimpleActivityLogScreen> createState() => _SimpleActivityLogScreenState();
}

class _SimpleActivityLogScreenState extends State<SimpleActivityLogScreen> {
  final List<Map<String, dynamic>> _activities = [];
  DocumentSnapshot? _lastDocument;
  bool _isLoading = false;
  bool _hasMore = true;
  final int _pageSize = 30;

  @override
  void initState() {
    super.initState();
    _loadActivities();
  }

  Future<void> _loadActivities({bool isRefresh = false}) async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      if (isRefresh) {
        _activities.clear();
        _lastDocument = null;
        _hasMore = true;
      }
    });

    try {
      Query query = FirebaseFirestore.instance
          .collection('activityLogs')
          .orderBy('timestamp', descending: true)
          .limit(_pageSize);

      if (_lastDocument != null && !isRefresh) {
        query = query.startAfterDocument(_lastDocument!);
      }

      final snapshot = await query.get();

      if (snapshot.docs.isNotEmpty) {
        final newActivities = snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          data['id'] = doc.id;
          return data;
        }).toList();

        setState(() {
          if (isRefresh) {
            _activities.clear();
          }
          _activities.addAll(newActivities);
          _lastDocument = snapshot.docs.last;
          _hasMore = snapshot.docs.length == _pageSize;
        });
      } else {
        setState(() {
          _hasMore = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading activities: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _refreshActivities() async {
    await _loadActivities(isRefresh: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text('Recent Activity'),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshActivities,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshActivities,
        child: _activities.isEmpty && _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _activities.isEmpty
            ? const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.history, size: 64, color: Colors.grey),
              SizedBox(height: 16),
              Text(
                'No recent activities',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        )
            : ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _activities.length + (_hasMore ? 1 : 0),
          itemBuilder: (context, index) {
            if (index == _activities.length) {
              // Load more button
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: _isLoading
                      ? const CircularProgressIndicator()
                      : ElevatedButton(
                    onPressed: () => _loadActivities(),
                    child: const Text('Load More'),
                  ),
                ),
              );
            }

            final activity = _activities[index];
            return _buildActivityItem(activity);
          },
        ),
      ),
    );
  }

  Widget _buildActivityItem(Map<String, dynamic> activity) {
    final action = activity['action'] ?? 'unknown_action';
    final timestamp = activity['timestamp'] as Timestamp?;
    final userId = activity['userId'] ?? 'system';
    final userName = activity['userName'] ?? 'Unknown User';
    final description = activity['description'] ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          backgroundColor: _getActivityColor(action).withOpacity(0.2),
          child: Icon(
            _getActivityIcon(action),
            color: _getActivityColor(action),
            size: 20,
          ),
        ),
        title: Text(
          _formatActivityTitle(action),
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            if (description.isNotEmpty) ...[
              Text(
                description,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[700],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
            ],
            Row(
              children: [
                // Icon(
                //   Icons.person,
                //   size: 14,
                //   color: Colors.grey[600],
                // ),
                // const SizedBox(width: 4),
                // Text(
                //   userName,
                //   style: TextStyle(
                //     fontSize: 12,
                //     color: Colors.grey[600],
                //   ),
                // ),
                const Spacer(),
                if (timestamp != null)
                  Text(
                    _formatTimestamp(timestamp.toDate()),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[500],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getActivityColor(String action) {
    switch (action.toLowerCase()) {
      case 'user_created':
      case 'user_activated':
      case 'event_published':
      case 'verification_approved':
        return Colors.green;
      case 'user_deleted':
      case 'user_deactivated':
      case 'event_cancelled':
      case 'verification_rejected':
        return Colors.red;
      case 'user_updated':
      case 'event_updated':
      case 'verification_pending':
        return Colors.orange;
      case 'user_login':
      case 'event_created':
      case 'admin_action':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  IconData _getActivityIcon(String action) {
    switch (action.toLowerCase()) {
      case 'user_created':
        return Icons.person_add;
      case 'user_deleted':
        return Icons.person_remove;
      case 'user_updated':
        return Icons.person;
      case 'user_login':
        return Icons.login;
      case 'user_activated':
        return Icons.check_circle;
      case 'user_deactivated':
        return Icons.block;
      case 'event_created':
        return Icons.event_available;
      case 'event_updated':
        return Icons.edit;
      case 'event_published':
        return Icons.publish;
      case 'event_cancelled':
        return Icons.event_busy;
      case 'verification_approved':
        return Icons.verified_user;
      case 'verification_rejected':
        return Icons.cancel;
      case 'verification_pending':
        return Icons.hourglass_empty;
      case 'admin_action':
        return Icons.admin_panel_settings;
      case 'system_event':
        return Icons.computer;
      default:
        return Icons.info;
    }
  }

  String _formatActivityTitle(String action) {
    switch (action.toLowerCase()) {
      case 'user_created':
        return 'New User Registered';
      case 'user_deleted':
        return 'User Account Deleted';
      case 'user_updated':
        return 'Profile Updated';
      case 'user_login':
        return 'User Login';
      case 'user_activated':
        return 'Account Activated';
      case 'user_deactivated':
        return 'Account Deactivated';
      case 'event_created':
        return 'Event Created';
      case 'event_updated':
        return 'Event Updated';
      case 'event_published':
        return 'Event Published';
      case 'event_cancelled':
        return 'Event Cancelled';
      case 'verification_approved':
        return 'Verification Approved';
      case 'verification_rejected':
        return 'Verification Rejected';
      case 'verification_pending':
        return 'Verification Submitted';
      case 'admin_action':
        return 'Admin Action';
      case 'system_event':
        return 'System Event';
      default:
        return action.replaceAll('_', ' ').split(' ').map((word) =>
        word.isNotEmpty ? word[0].toUpperCase() + word.substring(1) : word
        ).join(' ');
    }
  }

  String _formatTimestamp(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return DateFormat('MMM d, yyyy').format(dateTime);
    }
  }
}
