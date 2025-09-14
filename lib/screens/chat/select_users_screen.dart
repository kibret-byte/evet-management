import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_event/models/artist_profile.dart';
import '../../providers/auth_provider.dart';
import 'package:final_event/services/artist_profile_service.dart';
import '../../utils/safe_context.dart';

class SelectUsersScreen extends StatefulWidget {
  final List<String> existingMemberIds;

  const SelectUsersScreen({
    super.key,
    required this.existingMemberIds,
  });

  @override
  State<SelectUsersScreen> createState() => _SelectUsersScreenState();
}

class _SelectUsersScreenState extends State<SelectUsersScreen> {
  final List<ArtistProfile> _profiles = [];
  final Set<String> _selectedUserIds = {};
  bool _isLoading = true;
  String? _error;
  final ArtistProfileService _profileService = ArtistProfileService();

  @override
  void initState() {
    super.initState();
    _loadProfiles();
  }

  Future<void> _loadProfiles() async {
    try {
      final profiles = await _profileService.getAllProfiles();
      final currentUserId = context.read<AuthProviderAuth>().user?.uid;

      if (mounted) {
        setState(() {
          _profiles.clear();
          _profiles.addAll(
            profiles.where((profile) =>
                profile.userId.isNotEmpty &&
                profile.userId != currentUserId &&
                !widget.existingMemberIds.contains(profile.userId)),
          );
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Users'),
        actions: [
          if (_selectedUserIds.isNotEmpty)
            TextButton(
              onPressed: () {
                SafeContext.safePop(context);
              },
              child: Text(
                'Done (${_selectedUserIds.length})',
                style: const TextStyle(color: Colors.white),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text('Error: $_error'))
              : _profiles.isEmpty
                  ? const Center(child: Text('No users available to add'))
                  : ListView.builder(
                      itemCount: _profiles.length,
                      itemBuilder: (context, index) {
                        final profile = _profiles[index];
                        final isSelected = _selectedUserIds.contains(profile.userId);

                        return ListTile(
                          leading: CircleAvatar(
                            child: Text(profile.firstName[0].toUpperCase()),
                          ),
                          title: Text('${profile.firstName} ${profile.lastName}'),
                          subtitle: Text(profile.email),
                          trailing: Checkbox(
                            value: isSelected,
                            onChanged: (bool? value) {
                              setState(() {
                                if (value == true) {
                                  _selectedUserIds.add(profile.userId);
                                } else {
                                  _selectedUserIds.remove(profile.userId);
                                }
                              });
                            },
                          ),
                          onTap: () {
                            setState(() {
                              if (isSelected) {
                                _selectedUserIds.remove(profile.userId);
                              } else {
                                _selectedUserIds.add(profile.userId);
                              }
                            });
                          },
                        );
                      },
                    ),
    );
  }
}
