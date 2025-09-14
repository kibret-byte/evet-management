import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_event/models/chat.dart';
import '../../providers/auth_provider.dart';
import '../../models/user_role.dart';
import 'package:final_event/services/chat_service.dart';
import '../../widgets/common/app_drawer.dart';

import '../../models/broad_cast_summary_1.dart';

class BroadcastListPage extends StatelessWidget {
  const BroadcastListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = context.read<AuthProviderAuth>().user?.uid;
    if (userId == null) return const SizedBox.shrink();

    // Check if user is admin
    final authProvider = context.read<AuthProviderAuth>();
    final userRole = authProvider.userRole;
    
    if (userRole != UserRole.admin) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Access Denied'),
          leading: Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.menu),
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          ),
        ),
        drawer: const AppDrawer(),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.admin_panel_settings,
                size: 64,
                color: Colors.grey,
              ),
              SizedBox(height: 16),
              Text(
                'Admin Only Feature',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Broadcast functionality is only available to administrators.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ),
      );
    }
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Broadcasts'),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
      ),
      drawer: const AppDrawer(),
      body: StreamBuilder<List<Chat>>(
        stream: ChatService().getUserChats(userId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error loading broadcasts: ${snapshot.error}'));
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text('No broadcasts found'),
            );
          }

          // Filter broadcasts only (if you have a 'type' field)
          final broadcasts = snapshot.data!
              .where((chat) => chat.type == ChatType.broadcast)
              .toList();

          if (broadcasts.isEmpty) {
            return const Center(
              child: Text('No broadcasts found'),
            );
          }

          // Group broadcasts by broadcastId
          final Map<String, List<Chat>> groupedBroadcasts = {};
          for (final broadcast in broadcasts) {
            final key = broadcast.broadcastId ?? broadcast.id; // fallback if no broadcastId
            groupedBroadcasts.putIfAbsent(key, () => []).add(broadcast);
          }

          final broadcastSummaries = groupedBroadcasts.entries.map((entry) {
            final id = entry.key;
            final group = entry.value;

            final representative = group.first;
            // 🚫 Skip groups without a valid broadcastId
            if (representative.broadcastId == null || representative.broadcastId!.isEmpty) {
              return null;
            }
            final uniqueParticipants = <String>{};
            for (var chat in group) {
              uniqueParticipants.addAll(chat.participants);
            }

            DateTime? lastMessageTime;
            for (var chat in group) {
              if (chat.lastMessageTime != null) {
                if (lastMessageTime == null || chat.lastMessageTime!.isAfter(lastMessageTime)) {
                  lastMessageTime = chat.lastMessageTime;
                }
              }
            }

            // 🔍 Log detailed broadcast info
            debugPrint('''
              📢 Broadcast Group:
              - Broadcast ID: $id
              - Name: ${representative.name}
              - broadcastId: ${representative.broadcastId}
              - Created By: ${representative.createdBy}
              - Created At: ${representative.createdAt}
              - Participants Count: ${uniqueParticipants.length}
              - Participants: ${uniqueParticipants.join(', ')}
              - Last Message Time: ${lastMessageTime?.toIso8601String() ?? 'None'}
              ''');

            return BroadcastSummary(
              id: id,
              name: representative.name,
              broadcastId: representative.broadcastId ?? "",
              createdBy: representative.createdBy,
              createdAt: representative.createdAt,
              participantsCount: uniqueParticipants.length - 1,
              participants: uniqueParticipants.toList(),
              lastMessageTime: lastMessageTime,
            );
          }).whereType<BroadcastSummary>().toList();

          return ListView.separated(
            itemCount: broadcastSummaries.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final summary = broadcastSummaries[index];
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.orange,
                  child: const Icon(Icons.campaign, color: Colors.white),
                ),
                title: Text(summary.name),
                subtitle: Text('${summary.participantsCount} recipients'),
                trailing: Text(
                  summary.lastMessageTime != null
                      ? _formatTime(summary.lastMessageTime as DateTime)
                      : 'No activity',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                //
                // onTap: () {
                //   final group = groupedBroadcasts[summary['id']]!;
                //   final representative = group.first; // pick any representative chat
                //
                //   Navigator.push(
                //     context,
                //     MaterialPageRoute(
                //       builder: (context) => BroadcastDetailPage(broadcast: representative),
                //     ),
                //   );
                // },
              );
            },
          );
        },
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
} 