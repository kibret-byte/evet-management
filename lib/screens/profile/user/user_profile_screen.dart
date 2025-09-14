import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../models/user_detail.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/user_service.dart';
import '../../../utils/safe_context.dart';

class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  UserDetails? userDetails;
  bool isLoading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _loadUserDetails();
  }

  Future<void> _loadUserDetails() async {
    try {
      final currentUser = context.read<AuthProviderAuth>().user;
      if (currentUser != null) {
        final userService = UserService();
        final details = await userService.getUserDetails(currentUser.uid);
        if (mounted) {
          setState(() {
            userDetails = details;
            isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e.toString();
          isLoading = false;
        });
      }
    }
  }

  Future<void> _editProfile() async {
    final result = await SafeContext.of(context).navigateToNamedAsync('/edit-profile');
    if (result == true) {
      _loadUserDetails(); // Reload after editing
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: _editProfile,
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Error: $error'),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            isLoading = true;
                            error = null;
                          });
                          _loadUserDetails();
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : userDetails == null
                  ? const Center(
                      child: Text('User details not found'),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: CircleAvatar(
                              radius: 50,
                              backgroundColor: Colors.grey[300],
                              child: Text(
                                userDetails!.firstName.isNotEmpty
                                    ? userDetails!.firstName[0].toUpperCase()
                                    : 'U',
                                style: const TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Center(
                            child: Text(
                              '${userDetails!.firstName} ${userDetails!.lastName}',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          ),
                          const SizedBox(height: 24),
                          _buildInfoRow('Email', userDetails!.email),
                          if (userDetails!.phone != null)
                            _buildInfoRow('Phone', userDetails!.phone!),
                          if (userDetails!.bio != null)
                            _buildInfoRow('Bio', userDetails!.bio!),
                          if (userDetails!.location != null)
                            _buildInfoRow('Location', userDetails!.location!),
                          if (userDetails!.website != null)
                            _buildInfoRow('Website', userDetails!.website!),
                        ],
                      ),
                    ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
          ),
          const Divider(),
        ],
      ),
    );
  }
}
