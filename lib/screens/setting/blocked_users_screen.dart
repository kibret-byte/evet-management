import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_event/models/content_moderation.dart';
import 'package:final_event/services/content_moderation_service.dart';
import 'package:final_event/providers/auth_provider.dart';
import 'package:final_event/utils/performance_monitor.dart';
import 'package:final_event/utils/memory_optimizer.dart';
import 'package:final_event/utils/safe_context.dart';

class BlockedUsersScreen extends StatefulWidget {
  const BlockedUsersScreen({super.key});

  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen>
    with MemoryOptimizedWidget<BlockedUsersScreen> {
  final ContentModerationService _moderationService = ContentModerationService();

  @override
  Widget build(BuildContext context) {
    PerformanceMonitor().startOperation('blocked_users_screen_build');
    final currentUserId = context.read<AuthProviderAuth>().user?.uid;
    if (currentUserId == null) {
      return const Scaffold(
        body: Center(child: Text('User not authenticated')),
      );
    }

    PerformanceMonitor().endOperation('blocked_users_screen_build');
    return Scaffold(
      appBar: AppBar(
        title: const Text('Blocked Users'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<UserBlock>>(
        stream: _moderationService.getBlockedUsers(currentUserId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}'),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final blockedUsers = snapshot.data!;

          if (blockedUsers.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.block_outlined,
                    size: 64,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'No blocked users',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Users you block will appear here',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: blockedUsers.length,
            itemBuilder: (context, index) {
              final block = blockedUsers[index];
              return _buildBlockedUserCard(block);
            },
          );
        },
      ),
    );
  }

  Widget _buildBlockedUserCard(UserBlock block) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Colors.grey,
          child: Icon(Icons.person, color: Colors.white),
        ),
        title: Text(
          'User ${block.blockedUserId.substring(0, 8)}...',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Blocked on: ${_formatDate(block.blockedAt)}'),
            if (block.reason != null && block.reason!.isNotEmpty)
              Text('Reason: ${block.reason}'),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.person_remove, color: Colors.blue),
          onPressed: () => _unblockUser(block),
        ),
      ),
    );
  }

  Future<void> _unblockUser(UserBlock block) async {
    final currentUserId = context.read<AuthProviderAuth>().user?.uid;
    if (currentUserId == null) return;

    try {
      await _moderationService.unblockUser(
        blockerId: currentUserId,
        blockedUserId: block.blockedUserId,
      );

      SafeContext.of(context).showSnackBar(
        const SnackBar(
          content: Text('User unblocked successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      SafeContext.of(context).showSnackBar(
        SnackBar(
          content: Text('Error unblocking user: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _formatDate(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
  }
} 