import 'package:final_event/screens/chat/select_users_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_event/models/chat.dart';
import 'package:final_event/models/user.dart';
import '../../providers/auth_provider.dart';
import '../../models/user_role.dart';
import 'package:final_event/services/chat_service.dart';
import 'package:final_event/services/user_service.dart';
import 'package:final_event/constants/app_constants.dart';
import 'package:final_event/screens/chat/chat_room_screen.dart';
import 'package:final_event/utils/firebase_error_handler.dart';

import '../../config/app_routes.dart';
import '../../models/artist_profile.dart';
import '../../services/artist_profile_service.dart';
import '../../utils/premium_access_checker.dart';
import '../../services/access_control_service.dart';
import '../../widgets/common/subscription_dialog.dart';
import '../../utils/safe_context.dart';

class GroupDetailPage extends StatefulWidget {
  final Chat group;

  const GroupDetailPage({super.key, required this.group});

  @override
  State<GroupDetailPage> createState() => _GroupDetailPageState();
}

class _GroupDetailPageState extends State<GroupDetailPage> {
  final _nameController = TextEditingController();
  bool _isLoading = false;
  bool _isAdmin = false;
  final ArtistProfileService _profileService = ArtistProfileService();
  final Map<String, ArtistProfile> _profileCache = {};

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.group.name;
    _checkAdminStatus();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _checkAdminStatus() async {
    final userId = context.read<AuthProviderAuth>().user?.uid;
    if (userId == null) return;

    try {
      final participants = await ChatService()
          .getChatParticipants(widget.group.id)
          .first;

      final userParticipant = participants.firstWhere(
            (p) => p.userId == userId,
        orElse: () => ChatParticipant(
          userId: userId,
          role: 'member',
          joinedAt: DateTime.now(),
        ),
      );

      setState(() {
        _isAdmin = userParticipant.role == 'admin';
      });
    } catch (e) {
      debugPrint('Error checking admin status: $e');
    }
  }

  Future<ArtistProfile?> _getProfile(String userId) async {
    if (_profileCache.containsKey(userId)) {
      return _profileCache[userId];
    }

    try {
      final profile = await _profileService.loadProfile(userId);
      if (mounted) {
        setState(() {
          _profileCache[userId] = profile!;
        });
      }
      return profile;
    } catch (e) {
      debugPrint('Error getting profile $userId: $e');
      return null;
    }
  }

  Future<void> _updateGroupName() async {
    final newName = _nameController.text.trim();
    if (newName.isEmpty || newName == widget.group.name) return;

    setState(() => _isLoading = true);

    try {
      await ChatService().updateGroupName(widget.group.id, newName);
      if (mounted) {
        SafeContext.safeShowSnackBar(context, 'Group name updated');
      }
    } catch (e) {
      if (mounted) {
        SafeContext.safeShowSnackBar(context, 'Error updating group name: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _addMembers() async {
    final userId = context.read<AuthProviderAuth>().user?.uid;
    if (userId == null) return;

    final result = await SafeContext.safeExecuteAsync(
      context,
      () async {
        return await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SelectUsersScreen(
              existingMemberIds: widget.group.participants,
            ),
          ),
        );
      },
    );

    if (result != null && result is List<String> && result.isNotEmpty) {
      setState(() => _isLoading = true);

      try {
        await ChatService().addParticipants(widget.group.id, result);
        if (mounted) {
          SafeContext.safeShowSnackBar(context, '${result.length} members added');
        }
      } catch (e) {
        if (mounted) {
          SafeContext.safeShowSnackBar(context, 'Error adding members: $e');
        }
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  Future<void> _removeMember(String userId) async {
    final currentUserId = context.read<AuthProviderAuth>().user?.uid;
    if (currentUserId == null) return;

    // Don't allow removing yourself if you're an admin
    if (userId == currentUserId && _isAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Admins cannot remove themselves. Transfer admin role first.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await ChatService().removeParticipants(widget.group.id, [userId]);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Member removed')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error removing member: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _leaveGroup() async {
    final userId = context.read<AuthProviderAuth>().user?.uid;
    if (userId == null) return;

    // If admin and there are other members, show warning
    if (_isAdmin && widget.group.participants.length > 1) {
      final shouldProceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Leave Group?'),
          content: const Text(
            'You are an admin of this group. If you leave, you will need to be added back by another admin.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Leave Anyway'),
            ),
          ],
        ),
      );

      if (shouldProceed != true) return;
    }

    setState(() => _isLoading = true);

    try {
      await ChatService().removeParticipants(widget.group.id, [userId]);
      if (mounted) {
        Navigator.popUntil(context, (route) => route.isFirst);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error leaving group: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _deleteGroup() async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Group?'),
        content: const Text(
          'This will permanently delete the group and all its messages. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (shouldDelete != true) return;

    setState(() => _isLoading = true);

    try {
      await ChatService().deleteChat(widget.group.id);
      if (mounted) {
        Navigator.popUntil(context, (route) => route.isFirst);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting group: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _openChat() async {
    // Check if user is admin first
    final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
    final userRole = authProvider.userRole;
    
    if (userRole == UserRole.admin) {
      // Admin has direct access to group chat
      SafeContext.safeNavigate(
        context,
        ChatRoomScreen(chat: widget.group),
      );
    } else {
      // Check premium access for non-admin users
      final hasPremium = await PremiumAccessChecker.hasPremiumFeature(
        context,
        AccessControlService.featureGroupChat,
      );
      if (!hasPremium) {
        SafeContext.safeShowDialog(
          context,
          (context) => SubscriptionDialog(
            title: 'Group Chat Feature Locked',
            message: 'Group chat is a premium feature. Subscribe to access group conversations.',
            featureName: 'Group Chat',
            benefits: [
              'Create Unlimited Group Chats',
              'Add Multiple Participants',
              'Group Chat Management',
              'File & Media Sharing',
              'Real-time Notifications',
              'Chat History & Search',
            ],
          ),
        );
        return;
      }
      SafeContext.safeNavigate(
        context,
        ChatRoomScreen(chat: widget.group),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.read<AuthProviderAuth>().user?.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Group Details'),
        actions: [
          if (_isAdmin)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: _updateGroupName,
              tooltip: 'Edit Group Name',
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.defaultPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Group info card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: Colors.green,
                          child: const Icon(Icons.group, size: 30, color: Colors.white),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (_isAdmin) ...[
                                TextField(
                                  controller: _nameController,
                                  decoration: const InputDecoration(
                                    labelText: 'Group Name',
                                    border: OutlineInputBorder(),
                                  ),
                                  onSubmitted: (_) => _updateGroupName(),
                                ),
                              ] else ...[
                                Text(
                                  widget.group.name,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ],
                              const SizedBox(height: 8),
                              Text(
                                'Created on ${_formatDate(widget.group.createdAt)}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '${widget.group.participants.length} Members',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Action buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _ActionButton(
                  icon: Icons.chat,
                  label: 'Chat',
                  onPressed: _openChat,
                ),
                if (_isAdmin)
                  _ActionButton(
                    icon: Icons.person_add,
                    label: 'Add',
                    onPressed: _addMembers,
                  ),
                _ActionButton(
                  icon: Icons.exit_to_app,
                  label: 'Leave',
                  onPressed: _leaveGroup,
                ),
                if (_isAdmin)
                  _ActionButton(
                    icon: Icons.delete,
                    label: 'Delete',
                    onPressed: _deleteGroup,
                    color: Colors.red,
                  ),
              ],
            ),

            const SizedBox(height: 24),

            // Members list
            const Text(
              'Members',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),

            StreamBuilder<List<ChatParticipant>>(
              stream: ChatService().getChatParticipants(widget.group.id),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text('Error loading members: ${snapshot.error}'),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(
                    child: Text('No members found'),
                  );
                }

                final participants = snapshot.data!;

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: participants.length,
                  itemBuilder: (context, index) {
                    final participant = participants[index];
                    final isCurrentUser = participant.userId == userId;

                    return FutureBuilder<ArtistProfile?>(
                      future: _getProfile(participant.userId),
                      builder: (context, profileSnapshot) {
                        final profile = profileSnapshot.data;
                        final name = profile != null
                            ? '${profile.firstName} ${profile.lastName}'
                            : 'Unknown User';

                        return ListTile(
                          leading: CircleAvatar(
                            child: profile != null
                                ? Text(profile.firstName[0].toUpperCase())
                                : const Icon(Icons.person),
                          ),
                          title: Text(
                            isCurrentUser ? '$name (You)' : name,
                          ),
                          subtitle: Text('Role: ${participant.role}'),
                          trailing: _isAdmin && !isCurrentUser
                              ? IconButton(
                            icon: const Icon(Icons.remove_circle_outline),
                            color: Colors.red,
                            onPressed: () => _removeMember(participant.userId),
                            tooltip: 'Remove from group',
                          )
                              : null,
                        );
                      },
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

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final Color? color;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(icon),
          onPressed: onPressed,
          color: color,
          iconSize: 28,
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: color,
          ),
        ),
      ],
    );
  }
}
