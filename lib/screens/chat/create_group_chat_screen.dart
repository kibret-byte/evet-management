import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_event/models/chat.dart';
import '../../providers/auth_provider.dart';
import 'package:final_event/services/chat_service.dart';
import 'package:final_event/constants/app_constants.dart';
import '../../widgets/premium_feature_widget.dart';
import '../../services/access_control_service.dart';

import '../../models/artist_profile.dart';
import '../../services/artist_profile_service.dart';

class CreateGroupChatScreen extends StatefulWidget {
  const CreateGroupChatScreen({super.key});

  @override
  State<CreateGroupChatScreen> createState() => _CreateGroupChatScreenState();
}

class _CreateGroupChatScreenState extends State<CreateGroupChatScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final Set<String> _selectedParticipants = {};
  bool _isLoading = false;
  bool _isLoadingUsers = true;
  String? _errorMessage;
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
      _errorMessage = null;
    });

    try {
      final profiles = await _profileService.getAllProfiles();
      setState(() {
        _allProfiles = profiles;
        _isLoadingUsers = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load profiles: $e';
        _isLoadingUsers = false;
      });
    }
  }


  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _createGroupChat() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedParticipants.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one participant')),
      );
      return;
    }

    final userId = context.read<AuthProviderAuth>().user?.uid;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You must be logged in to create a group')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final groupName = _nameController.text.trim();
      if (groupName.isEmpty) {
        throw Exception('Group name cannot be empty');
      }

      await ChatService().createGroup(
        name: groupName,
        type: ChatType.group,
        participants: [..._selectedParticipants, userId],
        createdBy: userId,
        metadata: {
          'createdAt': DateTime.now().toIso8601String(),
          'memberCount': _selectedParticipants.length + 1,
        },
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Group created successfully')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      debugPrint('Error creating group: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating group: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Dismiss',
              textColor: Colors.white,
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
              },
            ),
          ),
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
    final theme = Theme.of(context);
    
    final filteredUsers = _allProfiles
        .where((user) => user.userId != currentUserId && user.userId.trim().isNotEmpty)
        .toList();

    return PremiumFeatureWidget(
      feature: AccessControlService.featureGroupChat,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Create Group Chat'),
          elevation: 0,
          backgroundColor: theme.primaryColor,
          foregroundColor: Colors.white,
        ),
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
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: 'Group Name',
                      prefixIcon: Icon(Icons.group, color: theme.primaryColor),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter a group name';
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
                        'Select Participants',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: theme.primaryColor,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: theme.primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_selectedParticipants.length} selected',
                          style: TextStyle(
                            color: theme.primaryColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                if (_isLoadingUsers)
                  const Expanded(
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_errorMessage != null)
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
                          const SizedBox(height: 16),
                          Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _loadProfiles,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Retry'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.primaryColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (filteredUsers.isEmpty)
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.people_outline, size: 48, color: Colors.grey),
                          const SizedBox(height: 16),
                          Text(
                            'No users available',
                            style: theme.textTheme.titleMedium?.copyWith(color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.builder(
                      itemCount: filteredUsers.length,
                      itemBuilder: (context, index) {
                        final user = filteredUsers[index];
                        final isSelected = _selectedParticipants.contains(user.userId);
                        if (user.userId.trim().isEmpty) return const SizedBox.shrink();

                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: isSelected ? theme.primaryColor.withOpacity(0.1) : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected ? theme.primaryColor : Colors.grey.withOpacity(0.2),
                            ),
                          ),
                          child: CheckboxListTile(
                            title: Text(
                              user.firstName + user.lastName,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: isSelected ? theme.primaryColor : null,
                              ),
                            ),
                            subtitle: Text(
                              user.email,
                              style: TextStyle(
                                color: isSelected ? theme.primaryColor.withOpacity(0.7) : Colors.grey,
                              ),
                            ),
                            secondary: CircleAvatar(
                              backgroundColor: isSelected ? theme.primaryColor : Colors.grey.shade200,
                              child: Text(
                                user.firstName[0].toUpperCase(),
                                style: TextStyle(
                                  color: isSelected ? Colors.white : Colors.grey.shade700,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            value: isSelected,
                            activeColor: theme.primaryColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            onChanged: (selected) {
                              setState(() {
                                if (selected == true) {
                                  _selectedParticipants.add(user.userId);
                                } else {
                                  _selectedParticipants.remove(user.userId);
                                }
                              });
                            },
                          ),
                        );
                      },
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.all(AppConstants.defaultPadding),
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _createGroupChat,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                      backgroundColor: theme.primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      elevation: 2,
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Text(
                            'Create Group',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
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
