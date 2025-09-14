import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_event/models/chat.dart';
import '../../providers/auth_provider.dart';
import '../../models/user_role.dart';
import 'package:final_event/services/chat_service.dart';
import 'package:final_event/constants/app_constants.dart';
import 'package:final_event/screens/chat/chat_room_screen.dart';
import '../../widgets/common/app_drawer.dart';

import '../../models/artist_profile.dart';
import '../../models/broad_cast_summary_1.dart';
import '../../services/artist_profile_service.dart';
import '../../services/access_control_service.dart';
import '../../utils/premium_access_checker.dart';
import '../../widgets/common/subscription_dialog.dart';
import '../../utils/safe_context.dart';

class BroadcastDetailPage extends StatefulWidget {
  // final Chat broadcast;
  final Chat broadcast;
  final BroadcastSummary summary;
  const BroadcastDetailPage({
    Key? key,
    required this.broadcast,
    required this.summary,
  });

  @override
  State<BroadcastDetailPage> createState() => _BroadcastDetailPageState();
}

class _BroadcastDetailPageState extends State<BroadcastDetailPage> {
  bool _isLoading = false;
  final ArtistProfileService _profileService = ArtistProfileService();
  final Map<String, ArtistProfile> _profileCache = {};

  Future<ArtistProfile?> _getProfile(String userId) async {
    if (_profileCache.containsKey(userId)) {
      return _profileCache[userId];
    }

    try {
      final profile = await _profileService.loadProfile(userId);
      if (mounted && profile != null) {
        setState(() {
          _profileCache[userId] = profile;
        });
      }
      return profile;
    } catch (e) {
      debugPrint('Error getting profile $userId: $e');
      return null;
    }
  }

  // Future<List<ArtistProfile?>> _getAllProfiles(List<String> userIds) async {
  //   final List<ArtistProfile?> profiles = [];
  //
  //   for (final userId in userIds) {
  //     if (_profileCache.containsKey(userId)) {
  //       profiles.add(_profileCache[userId]);
  //     } else {
  //       try {
  //         final profile = await _profileService.loadProfile(userId);
  //         if (mounted && profile != null) {
  //           setState(() {
  //             _profileCache[userId] = profile;
  //           });
  //         }
  //         profiles.add(profile);
  //       } catch (e) {
  //         debugPrint('Error loading profile for $userId: $e');
  //         profiles.add(null);
  //       }
  //     }
  //   }
  //
  //   return profiles;
  // }
  Future<List<ArtistProfile?>> _getAllProfiles(List<String> userIds) async {
    final List<ArtistProfile?> profiles = [];

    final List<String> toFetch = [];
    for (final id in userIds) {
      if (_profileCache.containsKey(id)) {
        profiles.add(_profileCache[id]);
      } else {
        toFetch.add(id);
      }
    }

    try {
      final fetched = await Future.wait(toFetch.map((id) async {
        try {
          final profile = await _profileService.loadProfile(id);
          if (mounted && profile != null) {
            setState(() {
              _profileCache[id] = profile;
            });
          }
          return profile;
        } catch (e) {
          debugPrint('Error loading profile $id: $e');
          return null;
        }
      }));

      profiles.addAll(fetched);
    } catch (e) {
      debugPrint('Error during parallel profile fetch: $e');
    }

    return profiles;
  }

  Future<void> _deleteBroadcast() async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Broadcast?'),
        content: const Text(
          'This will permanently delete the broadcast and all its messages. This action cannot be undone.',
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
      await ChatService().deleteChat(widget.broadcast.id);
      if (mounted) {
        Navigator.popUntil(context, (route) => route.isFirst);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting broadcast: $e')),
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
      // Admin has direct access to broadcast
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatRoomScreen(chat: widget.broadcast),
        ),
      );
    } else {
      // Show admin-only message for non-admin users
      SafeContext.safeShowDialog(
        context,
        (context) => AlertDialog(
          title: const Text('Admin Only Feature'),
          content: const Text('Broadcast functionality is only available to administrators.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.read<AuthProviderAuth>().user?.uid;
    final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
    final userRole = authProvider.userRole;
    final isCreator = widget.broadcast.createdBy == userId;

    // Check if user is admin
    if (userRole != UserRole.admin) {
      return Scaffold(
        drawer: const AppDrawer(),
        appBar: AppBar(
          title: const Text('Access Denied'),
          leading: Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.menu),
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          ),
        ),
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
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text('Admin Broadcast Details'),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.defaultPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Broadcast info card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const CircleAvatar(
                          radius: 30,
                          backgroundColor: Colors.orange,
                          child: Icon(Icons.campaign, size: 30, color: Colors.white),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.broadcast.name,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Broadcast ID: ${widget.broadcast.id}',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Created on ${_formatDate(widget.broadcast.createdAt)}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Text(
                    //   '${widget.broadcast.participants.length - 1} Recipients',
                    //   style: Theme.of(context).textTheme.titleMedium,
                    // ),
                    Text('${widget.summary.participantsCount} recipients',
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
                  label: 'View',
                  onPressed: _openChat,
                ),
                if (isCreator)
                  _ActionButton(
                    icon: Icons.delete,
                    label: 'Delete',
                    onPressed: _deleteBroadcast,
                    color: Colors.red,
                  ),
              ],
            ),

            const SizedBox(height: 24),

            const Text(
              'Recipients',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            FutureBuilder<List<ArtistProfile?>>(
              future: _getAllProfiles(
                widget.summary.participants.where((id) => id != userId).toList(),
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(child: Text('No recipients found'));
                }

                final profiles = snapshot.data!;

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: profiles.length,
                  itemBuilder: (context, index) {
                    final profile = profiles[index];
                    final name = profile != null
                        ? '${profile.firstName} ${profile.lastName}'
                        : 'Unknown User';

                    return ListTile(
                      leading: CircleAvatar(
                        child: profile != null
                            ? Text(profile.firstName[0].toUpperCase())
                            : const Icon(Icons.person),
                      ),
                      title: Text(name),
                      subtitle: Text(profile?.email ?? ''),
                    );
                  },
                );
              },
            ),


            // FutureBuilder<List<String>>(
            //   future: Future.value(
            //     widget.broadcast.participants
            //         .where((id) => id != userId)
            //         .toList(),
            //   ),
            //   builder: (context, snapshot) {
            //     if (!snapshot.hasData) {
            //       return const Center(child: CircularProgressIndicator());
            //     }
            //
            //     final recipients = snapshot.data!;
            //     if (recipients.isEmpty) {
            //       return const Center(child: Text('No recipients found'));
            //     }
            //
            //     return ListView.builder(
            //       shrinkWrap: true,
            //       physics: const NeverScrollableScrollPhysics(),
            //       itemCount: recipients.length,
            //       itemBuilder: (context, index) {
            //         final recipientId = recipients[index];
            //         return FutureBuilder<ArtistProfile?>(
            //           future: _getProfile(recipientId),
            //           builder: (context, profileSnapshot) {
            //             final profile = profileSnapshot.data;
            //             final name = profile != null
            //                 ? '${profile.firstName} ${profile.lastName}'
            //                 : 'Unknown User';
            //
            //             return ListTile(
            //               leading: CircleAvatar(
            //                 child: profile != null
            //                     ? Text(profile.firstName[0].toUpperCase())
            //                     : const Icon(Icons.person),
            //               ),
            //               title: Text(name),
            //               subtitle: Text(profile?.email ?? ''),
            //             );
            //           },
            //         );
            //       },
            //     );
            //   },
            // ),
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
