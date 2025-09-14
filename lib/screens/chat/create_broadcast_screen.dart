import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_event/models/user.dart';
import '../../providers/auth_provider.dart';
import '../../models/user_role.dart';
import 'package:final_event/services/chat_service.dart';
import 'package:final_event/services/user_service.dart';
import 'package:final_event/constants/app_constants.dart';
import '../../widgets/common/app_drawer.dart';
import '../../widgets/premium_feature_widget.dart';
import '../../services/access_control_service.dart';

import '../../models/artist_profile.dart';
import '../../services/artist_profile_service.dart';

class CreateBroadcastScreen extends StatefulWidget {
  const CreateBroadcastScreen({super.key});

  @override
  State<CreateBroadcastScreen> createState() => _CreateBroadcastScreenState();
}

class _CreateBroadcastScreenState extends State<CreateBroadcastScreen> {
  final _formKey = GlobalKey<FormState>();
  final _messageController = TextEditingController();
  final Set<String> _selectedRecipients = {};
  bool _isLoading = false;
  bool _isLoadingUsers = true;
  String? _errorMesse;

  final ArtistProfileService _profileService = ArtistProfileService();
  List<ArtistProfile> _allProfiles = [];

  @override
  void initState() {
    super.initState();
    _loadProfiles();
  }
  Future<void> _loadProfiles() async {
    setState(() {
      _isLoadingUsers = true;
      _errorMesse = null;
    });

    try {
      final profiles = await _profileService.getAllProfiles();
      setState(() {
        _allProfiles = profiles;
        _isLoadingUsers = false;
      });
    } catch (e) {
      setState(() {
        _errorMesse = 'Failed to load profiles: $e';
        _isLoadingUsers = false;
      });
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _sendBroadcast() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedRecipients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one recipient')),
      );
      return;
    }

    final userId = context.read<AuthProviderAuth>().user?.uid;
    if (userId == null) return;

    setState(() => _isLoading = true);

    try {
      await ChatService().createBroadcastMessage(
        senderId: userId,
        content: _messageController.text.trim(),
        recipients: _selectedRecipients.toList(),
      );
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sending broadcast: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.read<AuthProviderAuth>().user?.uid;
    final authProvider = context.read<AuthProviderAuth>();
    final userRole = authProvider.userRole;
    final theme = Theme.of(context);
    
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
    
    final filteredUsers = _allProfiles
        .where((user) => user.userId != currentUserId && user.userId.trim().isNotEmpty)
        .toList();

    return PremiumFeatureWidget(
      feature: AccessControlService.featureBroadcast,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Create Broadcast'),
          elevation: 0,
          backgroundColor: theme.primaryColor,
          foregroundColor: Colors.white,
        ),
        drawer: const AppDrawer(),
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                theme.primaryColor.withOpacity(0.1),
                Colors.white,
              ],
            ),
          ),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.all(AppConstants.defaultPadding),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.1),
                        spreadRadius: 1,
                        blurRadius: 10,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: TextFormField(
                    controller: _messageController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      labelText: 'Broadcast Message',
                      hintText: 'Enter your message to send to all selected recipients...',
                      prefixIcon: Icon(Icons.campaign, color: theme.primaryColor),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter a message';
                      }
                      return null;
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppConstants.defaultPadding),
                  child: Row(
                    children: [
                      Text(
                        'Select Recipients',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: theme.primaryColor,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${_selectedRecipients.length} selected',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                if (_isLoadingUsers)
                  const Expanded(
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_errorMesse != null)
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.error_outline, size: 48, color: Colors.red),
                          const SizedBox(height: 16),
                          Text(
                            _errorMesse!,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadProfiles,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (filteredUsers.isEmpty)
                  const Expanded(
                    child: Center(child: Text('No users available')),
                  )
                else
                  Expanded(
                    child: ListView.builder(
                      itemCount: filteredUsers.length,
                      itemBuilder: (context, index) {
                        final user = filteredUsers[index];
                        final isSelected = _selectedRecipients.contains(user.userId);
                        if (user.userId.trim().isEmpty) return const SizedBox.shrink(); // Skip invalid

                        return CheckboxListTile(
                          title: Text(user.firstName+user.lastName),
                          subtitle: Text(user.email),
                          secondary: CircleAvatar(
                            child: Text(user.firstName[0].toUpperCase()),
                          ),
                          value: isSelected,
                          onChanged: (selected) {
                            setState(() {
                              if (selected == true) {
                                debugPrint('[SelectRecipient] Adding ${user.userId}');
                                _selectedRecipients.add(user.userId);
                              } else {
                                debugPrint('[SelectRecipient] Removing ${user.userId}');
                                _selectedRecipients.remove(user.userId);
                              }
                              debugPrint('[SelectRecipient] Current selected: $_selectedRecipients');
                            });
                          },
                        );
                      },
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(AppConstants.defaultPadding),
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _sendBroadcast,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator()
                        : const Text('Send Broadcast'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
