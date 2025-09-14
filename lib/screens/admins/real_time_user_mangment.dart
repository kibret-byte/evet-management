import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../config/app_routes.dart';
import '../../config/custome_colors.dart';
import '../../services/enhanced_admin_service.dart';
import '../../widgets/common/app_drawer.dart';
import 'dart:async';

class RealTimeUserManagement extends StatefulWidget {
  const RealTimeUserManagement({super.key});

  @override
  State<RealTimeUserManagement> createState() => _RealTimeUserManagementState();
}

class _RealTimeUserManagementState extends State<RealTimeUserManagement> {
  final EnhancedAdminService _adminService = EnhancedAdminService();
  final TextEditingController _searchController = TextEditingController();

  String? _selectedRole;
  bool? _verificationFilter;
  final List<String> _selectedUsers = [];
  bool _isSelectionMode = false;

  // Debounce timer for search/filter
  Timer? _debounce;
  String? _debouncedSearch;
  String? _debouncedRole;
  bool? _debouncedVerification;

  // Using the same colors from EnhancedAdminEventCard
  static const Color _businessBadgeColor = Color(0xFFD1D5DB); // Light gray
  static const Color _freeBadgeColor = Color(0xFF10B981); // Green
  static const Color _heartCardColor =  Color(0xFFDBEAFE);//Color(0xFFFECDD3); // Light pink
  static const Color _messageCardColor = Color(0xFFDBEAFE); // Light blue
  static const Color _usersCardColor = Color(0xFFD1FAE5); // Light green

  @override
  void initState() {
    super.initState();
    _debouncedSearch = _searchController.text;
    _debouncedRole = _selectedRole;
    _debouncedVerification = _verificationFilter;
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      setState(() {
        _debouncedSearch = _searchController.text;
      });
    });
  }

  void _onRoleChanged(String? value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      setState(() {
        _selectedRole = value;
        _debouncedRole = value;
      });
    });
  }

  void _onVerificationChanged(bool? value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      setState(() {
        _verificationFilter = value;
        _debouncedVerification = value;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final cachedUsers = _adminService.cachedUsers;

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text('User Management'),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        actions: [
          if (_isSelectionMode) ...[
            IconButton(
              icon: const Icon(Icons.check_circle),
              onPressed: _selectedUsers.isNotEmpty ? () => _bulkActivateUsers(true) : null,
              tooltip: 'Activate Selected',
            ),
            IconButton(
              icon: const Icon(Icons.cancel),
              onPressed: _selectedUsers.isNotEmpty ? () => _bulkActivateUsers(false) : null,
              tooltip: 'Deactivate Selected',
            ),
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                setState(() {
                  _isSelectionMode = false;
                  _selectedUsers.clear();
                });
              },
            ),
          ] else
            IconButton(
              icon: const Icon(Icons.select_all),
              onPressed: () {
                setState(() {
                  _isSelectionMode = true;
                });
              },
              tooltip: 'Select Multiple',
            ),
        ],
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _adminService.getAllUsersStream(
          searchQuery: _debouncedSearch,
          roleFilter: _debouncedRole,
          verificationFilter: _debouncedVerification,
        ),
        builder: (context, snapshot) {
          final showCached = (snapshot.connectionState == ConnectionState.waiting || !snapshot.hasData) && cachedUsers != null && cachedUsers.isNotEmpty;
          final users = showCached ? cachedUsers : (snapshot.data ?? []);

          return ListView(
            padding: const EdgeInsets.only(top: 16, bottom: 16),
            children: [
              // Filter/Search UI as header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      decoration: const InputDecoration(
                        labelText: 'Search users...',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          SizedBox(
                            width: 220,
                            child: DropdownButtonFormField<String>(
                              value: _selectedRole,
                              decoration: const InputDecoration(
                                labelText: 'Filter by Role',
                                border: OutlineInputBorder(),
                              ),
                              items: const [
                                DropdownMenuItem(value: null, child: Text('All Roles')),
                                DropdownMenuItem(value: 'serviceProvider', child: Text('Service Providers')),
                                DropdownMenuItem(value: 'client', child: Text('Clients')),
                                DropdownMenuItem(value: 'admin', child: Text('Admins')),
                              ],
                              onChanged: _onRoleChanged,
                            ),
                          ),
                          const SizedBox(width: 16),
                          SizedBox(
                            width: 220,
                            child: DropdownButtonFormField<bool>(
                              value: _verificationFilter,
                              decoration: const InputDecoration(
                                labelText: 'Verification Status',
                                border: OutlineInputBorder(),
                              ),
                              items: const [
                                DropdownMenuItem(value: null, child: Text('All Users')),
                                DropdownMenuItem(value: true, child: Text('Verified')),
                                DropdownMenuItem(value: false, child: Text('Unverified')),
                              ],
                              onChanged: _onVerificationChanged,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (snapshot.connectionState == ConnectionState.waiting && !showCached)
                const Center(child: CircularProgressIndicator()),
              if (snapshot.hasError)
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error, size: 64, color: _heartCardColor),
                      const SizedBox(height: 16),
                      Text('Error: ${snapshot.error}'),
                      ElevatedButton(
                        onPressed: () => setState(() {}),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              if (!snapshot.hasError && users.isEmpty)
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.people_outline, size: 64, color: _businessBadgeColor),
                      const SizedBox(height: 16),
                      Text('No users found', style: TextStyle(color: _businessBadgeColor)),
                    ],
                  ),
                ),
              if (users.isNotEmpty)
                ...users.map((user) {
                  final userId = user['id'] as String;
                  final isSelected = _selectedUsers.contains(userId);
                  return _UserListItem(
                    user: user,
                    isSelected: isSelected,
                    isSelectionMode: _isSelectionMode,
                    onSelect: (selected) {
                      setState(() {
                        selected
                            ? _selectedUsers.add(userId)
                            : _selectedUsers.remove(userId);
                      });
                    },
                    onTap: () => _viewUserDetails(user),
                    onAction: (action) => _handleUserAction(action, user),
                  );
                }),
            ],
          );
        },
      ),
    );
  }

  void _handleUserAction(String action, Map<String, dynamic> user) async {
    final userId = user['id'] as String;
    switch (action) {
      case 'view':
        _viewUserDetails(user);
        break;
      case 'activate':
      case 'deactivate':
        await _toggleUserStatus(userId, action == 'activate');
        break;
      case 'delete':
        _confirmDeleteUser(user);
        break;
    }
  }

  void _viewUserDetails(Map<String, dynamic> user) {
    Navigator.pushNamed(
      context,
      AppRoutes.userProfile,
      arguments: user['id'],
    );
  }

  Future<void> _toggleUserStatus(String userId, bool activate) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'isActive': activate,
        'lastStatusUpdate': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('User ${activate ? 'activated' : 'deactivated'} successfully'),
          backgroundColor: activate ? _freeBadgeColor : _businessBadgeColor,
        ));
      }

      await _adminService.logActivity(
        action: activate ? 'user_activated' : 'user_deactivated',
        userId: userId,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error updating user status: $e'),
          backgroundColor: _heartCardColor,
        ));
      }
    }
  }

  void _confirmDeleteUser(Map<String, dynamic> user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              Icons.warning,
              color: Colors.red,
              size: 24,
            ),
            const SizedBox(width: 8),
            const Text(
              'Delete User',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to delete ${user['firstName']} ${user['lastName']}?',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'This action cannot be undone and will permanently remove the user from the system.',
              style: TextStyle(
                color: Colors.red,
                fontSize: 14,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteUser(user['id'] as String);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteUser(String userId) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).delete();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('User deleted successfully'),
          backgroundColor: _freeBadgeColor,
        ));
      }

      await _adminService.logActivity(action: 'user_deleted', userId: userId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error deleting user: $e'),
          backgroundColor: _heartCardColor,
        ));
      }
    }
  }

  Future<void> _bulkActivateUsers(bool activate) async {
    try {
      await _adminService.bulkUpdateUserStatus(_selectedUsers, activate);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('${_selectedUsers.length} users ${activate ? 'activated' : 'deactivated'}'),
          backgroundColor: _freeBadgeColor,
        ));
      }

      setState(() {
        _isSelectionMode = false;
        _selectedUsers.clear();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error updating users: $e'),
          backgroundColor: _heartCardColor,
        ));
      }
    }
  }
}

class _UserListItem extends StatelessWidget {
  final Map<String, dynamic> user;
  final bool isSelected;
  final bool isSelectionMode;
  final ValueChanged<bool> onSelect;
  final VoidCallback onTap;
  final ValueChanged<String> onAction;

  const _UserListItem({
    required this.user,
    required this.isSelected,
    required this.isSelectionMode,
    required this.onSelect,
    required this.onTap,
    required this.onAction,
  });

  // Using the same colors from EnhancedAdminEventCard
  static const Color _businessBadgeColor = Color(0xFFD1D5DB); // Light gray
  static const Color _freeBadgeColor = Color(0xFF10B981); // Green
  static const Color _heartCardColor = Color(0xFFFECDD3); // Light pink
  static const Color _messageCardColor = Color(0xFFDBEAFE); // Light blue
  static const Color _usersCardColor = Color(0xFFD1FAE5); // Light green

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: isSelectionMode
            ? Checkbox(
          value: isSelected,
          onChanged: (value) => onSelect(value ?? false),
        )
            : CircleAvatar(
          backgroundColor: _getRoleColor(user['role']),
          child: Text(
            _getInitials(user['firstName'], user['lastName']),
            style: const TextStyle(color: Colors.black87),
          ),
        ),
        title: Text(
          '${user['firstName'] ?? ''} ${user['lastName'] ?? ''}'.trim(),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(user['email'] ?? 'No email'),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildStatusChip(user['role']),
                  const SizedBox(width: 8),
                  if (user['isVerified'] == true)
                    Chip(
                      label: const Text('Verified', style: TextStyle(fontSize: 10, color: Colors.black87)),
                      backgroundColor: _freeBadgeColor,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  const SizedBox(width: 8),
                  Chip(
                    label: Text(
                      user['isActive'] == false ? 'Inactive' : 'Active',
                      style: const TextStyle(fontSize: 10, color: Colors.black87),
                    ),
                    backgroundColor: user['isActive'] == false
                        ? _heartCardColor
                        : _usersCardColor,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ],
              ),
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: onAction,
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'view',
              child: ListTile(
                leading: Icon(
                  Icons.visibility,
                  color: Colors.blue,
                  size: 20,
                ),
                title: Text(
                  'View Details',
                  style: TextStyle(
                    color: Colors.blue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                contentPadding: EdgeInsets.zero,
              ),
            ),
            PopupMenuItem(
              value: user['isActive'] == false ? 'activate' : 'deactivate',
              child: ListTile(
                leading: Icon(
                  user['isActive'] == false
                      ? Icons.check_circle
                      : Icons.cancel,
                  color: user['isActive'] == false ? Colors.green : Colors.orange,
                  size: 20,
                ),
                title: Text(
                  user['isActive'] == false
                      ? 'Activate'
                      : 'Deactivate',
                  style: TextStyle(
                    color: user['isActive'] == false ? Colors.green : Colors.orange,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                contentPadding: EdgeInsets.zero,
              ),
            ),
            if (user['role']?.toString().toLowerCase() != 'admin')
              PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  leading: Icon(
                    Icons.delete,
                    color: Colors.red,
                    size: 20,
                  ),
                  title: Text(
                    'Delete User',
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
          ],
        ),
        onTap: isSelectionMode ? () => onSelect(!isSelected) : onTap,
      ),
    );
  }

  Widget _buildStatusChip(String? role) {
    return Chip(
      label: Text(
        role?.toUpperCase() ?? 'USER',
        style: const TextStyle(fontSize: 10, color: Colors.black87),
      ),
      backgroundColor: _getRoleColor(role),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  Color _getRoleColor(String? role) {
    switch (role?.toLowerCase()) {
      case 'admin':
        return _heartCardColor; // Light pink for admin
      case 'organizer':
        return _messageCardColor; // Light blue for organizer
      case 'artist':
        return _businessBadgeColor; // Light gray for artist
      case 'serviceprovider':
        return _usersCardColor; // Light green for service provider
      case 'client':
        return _freeBadgeColor; // Green for client
      default:
        return _businessBadgeColor; // Default light gray
    }
  }

  String _getInitials(String? firstName, String? lastName) {
    final first = (firstName?.isNotEmpty == true) ? firstName![0] : '';
    final last = (lastName?.isNotEmpty == true) ? lastName![0] : '';
    return (first + last).toUpperCase();
  }
}
