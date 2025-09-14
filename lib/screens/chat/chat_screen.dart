import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_event/providers/auth_provider.dart';
import 'package:final_event/providers/access_control_provider.dart';
import 'package:final_event/screens/chat/chat_list_screen.dart';
import 'package:final_event/widgets/common/subscription_dialog.dart';
import 'package:final_event/models/user_role.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  bool _isLoading = true;
  bool _hasSubscription = false;

  @override
  void initState() {
    super.initState();
    _checkSubscription();
  }

  Future<void> _checkSubscription() async {
    final userId = context.read<AuthProviderAuth>().user?.uid;
    if (userId == null) return;

    try {
      final accessControlProvider = context.read<AccessControlProvider>();
      final userRole = context.read<AuthProviderAuth>().userRole;
      await accessControlProvider.initialize(userId, userRole: userRole);
      
      if (mounted) {
        setState(() {
          _hasSubscription = accessControlProvider.hasChatAccess;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chat')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    // Check if user is admin - admins have access to all features
    final userRole = context.read<AuthProviderAuth>().userRole;
    if (userRole == UserRole.admin) {
      return const ChatListScreen();
    }

    if (_hasSubscription) {
      return const ChatListScreen();
    } else {
      // Show subscription dialog directly instead of custom page
      WidgetsBinding.instance.addPostFrameCallback((_) {
        SubscriptionDialog.showForChat(context);
      });
      
      // Return a simple loading screen while dialog shows
      return Scaffold(
        appBar: AppBar(title: const Text('Chat')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
  }
}
