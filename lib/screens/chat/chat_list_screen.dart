import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_event/models/chat.dart';
import '../../providers/auth_provider.dart';
import '../../models/user_role.dart';
import 'package:final_event/services/chat_service.dart';
import 'package:final_event/config/app_routes.dart';
import 'package:final_event/constants/app_constants.dart';
import 'package:final_event/utils/firebase_error_handler.dart';
import 'package:final_event/screens/chat/chat_room_screen.dart';
import '../../widgets/common/app_drawer.dart';
import '../../widgets/premium_feature_widget.dart';
import '../../services/access_control_service.dart';
import '../../utils/premium_access_checker.dart';
import '../../widgets/common/subscription_dialog.dart';
import '../../providers/access_control_provider.dart';
import '../../utils/performance_monitor.dart';
import '../../utils/memory_optimizer.dart';
import '../../utils/safe_context.dart';
import 'group_list_screen.dart';
import 'broadcast/broadcast_list.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> with MemoryOptimizedWidget {
  final Map<String, Chat> _chatCache = {};
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    PerformanceMonitor().startOperation('chat_list_init');
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Initialize AccessControlProvider with user role
      final userId = context.read<AuthProviderAuth>().user?.uid;
      final userRole = context.read<AuthProviderAuth>().userRole;
      if (userId != null) {
        final accessControlProvider = context.read<AccessControlProvider>();
        await accessControlProvider.initialize(userId, userRole: userRole);
      }
      _isInitialized = true;
      PerformanceMonitor().endOperation('chat_list_init');
    });
  }

  @override
  void dispose() {
    _chatCache.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    PerformanceMonitor().startOperation('chat_list_build');
    
    final userId = context.read<AuthProviderAuth>().user?.uid;
    if (userId == null) return const SizedBox.shrink();

    return Scaffold(
      backgroundColor: Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text(
          'Chats',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 24,
            color: Colors.white,
          ),
        ),
        elevation: 0,
        backgroundColor: Theme.of(context).colorScheme.primary,
        iconTheme: const IconThemeData(color: Colors.white),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: const Icon(Icons.group_add, color: Colors.green),
              tooltip: 'Group Chat',
              onPressed: () async {
                // Check if user is admin first
                final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
                final userRole = authProvider.userRole;
                
                if (userRole == UserRole.admin) {
                  // Admin has direct access to group chat
                  SafeContext.safeNavigate(context, const GroupListPage());
                } else {
                  // Check premium access for non-admin users
                  final hasAccess = await PremiumAccessChecker.hasPremiumFeature(
                    context,
                    AccessControlService.featureGroupChat,
                  );
                  
                  if (hasAccess) {
                    SafeContext.safeNavigate(context, const GroupListPage());
                  } else {
                    SafeContext.safeShowDialog(
                      context,
                      (context) => SubscriptionDialog(
                        title: 'Group Chat Feature Locked',
                        message: 'Group chat is a premium feature. Subscribe to create and join group conversations.',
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
                  }
                }
              },
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: const Icon(Icons.campaign, color: Colors.orange),
              tooltip: 'Broadcast',
              onPressed: () async {
                // Check if user is admin first
                final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
                final userRole = authProvider.userRole;
                
                if (userRole == UserRole.admin) {
                  // Admin has direct access to broadcast
                  SafeContext.safeNavigate(context, const BroadcastListScreen());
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
              },
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: const AppDrawer(),
      body: Column(
        children: [
          Expanded(
            child: PremiumFeatureWidget(
              feature: AccessControlService.featureChat,
              child: StreamBuilder<List<Chat>>(
                stream: ChatService().getUserChats(userId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }
                  
                  if (snapshot.hasError) {
                    final error = snapshot.error.toString();
                    
                    if (error.contains('FAILED_PRECONDITION') && error.contains('requires an index')) {
                      final urlRegex = RegExp(r'https://console\.firebase\.google\.com[^\s]+');
                      final match = urlRegex.firstMatch(error);
                      final indexUrl = match != null ? error.substring(match.start, match.end) : '';
                      
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        showDialog(
                          context: context,
                          builder: (context) => MissingIndexDialog(indexUrl: indexUrl),
                        );
                      });
                    }
                    
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppConstants.defaultPadding),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.red.withOpacity(0.1),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.red.withOpacity(0.2),
                                    blurRadius: 12,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: const Icon(Icons.error_outline, size: 48, color: Colors.red),
                            ),
                            const SizedBox(height: 24),
                            Text(
                              'Error loading chats',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              FirebaseErrorHandler.handleFirestoreError(snapshot.error),
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(height: 24),
                            ElevatedButton.icon(
                              onPressed: () {
                                (context as Element).markNeedsBuild();
                              },
                              icon: const Icon(Icons.refresh),
                              label: const Text('Retry'),
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppConstants.defaultPadding),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(32),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Theme.of(context).primaryColor.withOpacity(0.1),
                                    Theme.of(context).primaryColor.withOpacity(0.2),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Theme.of(context).primaryColor.withOpacity(0.2),
                                    blurRadius: 16,
                                    spreadRadius: 4,
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.chat_bubble_outline,
                                size: 72,
                                color: Theme.of(context).primaryColor,
                              ),
                            ),
                            const SizedBox(height: 32),
                            Text(
                              'No Messages Yet',
                              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Start connecting with other users and begin your conversations',
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: Colors.grey[600],
                                height: 1.5,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 40),
                            ElevatedButton.icon(
                              onPressed: () {
                                Navigator.pushNamed(context, AppRoutes.allUsers);
                              },
                              icon: const Icon(Icons.people),
                              label: const Text('Find Users'),
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                elevation: 2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final chats = snapshot.data!;
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: chats.length,
                    itemBuilder: (context, index) {
                      final chat = chats[index];
                      return ChatListItem(chat: chat);
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: Consumer<AccessControlProvider>(
        builder: (context, accessControlProvider, _) {
          if (!accessControlProvider.hasChatAccess) return SizedBox.shrink();
          return FloatingActionButton.extended(
            onPressed: () {
              Navigator.pushNamed(context, AppRoutes.allUsers);
            },
            icon: const Icon(Icons.chat),
            label: const Text('New Chat'),
            elevation: 2,
          );
        },
      ),
    );
  }
}

class ChatListItem extends StatelessWidget {
  final Chat chat;

  const ChatListItem({super.key, required this.chat});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: InkWell(
          onTap: () {
            Navigator.pushNamed(context, AppRoutes.chatRoom, arguments: chat);
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Hero(
                  tag: 'chat_avatar_${chat.id}',
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          _getChatColor(chat.type, context),
                          _getChatColor(chat.type, context).withOpacity(0.8),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: _getChatColor(chat.type, context).withOpacity(0.3),
                          blurRadius: 12,
                          spreadRadius: 2,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        Center(
                          child: Icon(
                            _getChatIcon(chat.type),
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                        if (chat.type == ChatType.group)
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.green,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Theme.of(context).cardColor,
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.group,
                                color: Colors.white,
                                size: 12,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              chat.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                letterSpacing: 0.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (chat.lastMessageTime != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Theme.of(context).primaryColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                _formatTime(chat.lastMessageTime!),
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Theme.of(context).primaryColor,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              chat.lastMessage ?? 'No messages yet',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Colors.grey[600],
                                height: 1.3,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (chat.type == ChatType.broadcast)
                            Container(
                              margin: const EdgeInsets.only(left: 8),
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.orange.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.campaign,
                                    size: 14,
                                    color: Colors.orange[700],
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Broadcast',
                                    style: TextStyle(
                                      color: Colors.orange[700],
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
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
      ),
    );
    
    PerformanceMonitor().endOperation('chat_list_build');
  }

  IconData _getChatIcon(ChatType type) {
    switch (type) {
      case ChatType.direct:
        return Icons.person;
      case ChatType.group:
        return Icons.group;
      case ChatType.broadcast:
        return Icons.campaign;
    }
  }

  Color _getChatColor(ChatType type, BuildContext context) {
    switch (type) {
      case ChatType.direct:
        return Theme.of(context).primaryColor;
      case ChatType.group:
        return Colors.green;
      case ChatType.broadcast:
        return Colors.orange;
    }
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inDays > 0) {
      if (difference.inDays > 7) {
        return '${time.day}/${time.month}';
      }
      return '${difference.inDays}d';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m';
    } else {
      return 'now';
    }
  }
}

class MissingIndexDialog extends StatelessWidget {
  final String indexUrl;

  const MissingIndexDialog({Key? key, required this.indexUrl}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.warning_amber_rounded, color: Colors.orange[700]),
          ),
          const SizedBox(width: 12),
          const Text('Missing Index'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'The query requires an index. Click the button below to create it in Firebase Console.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          if (indexUrl.isNotEmpty)
            ElevatedButton.icon(
              onPressed: () {
                // Launch the URL
                // You might need url_launcher package
                // launchUrl(Uri.parse(indexUrl));
              },
              icon: const Icon(Icons.link),
              label: const Text('Create Index'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
            )
          else
            Text(
              'Index URL not available.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey[600],
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text('OK'),
        ),
      ],
    );
  }
}
