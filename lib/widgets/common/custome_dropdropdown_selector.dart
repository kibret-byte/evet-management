import 'package:flutter/material.dart';

import '../../models/user_role.dart';
import '../../providers/auth_provider.dart';


class RoleSelector extends StatefulWidget {
  final UserRole? initialValue;
  final Function(UserRole) onChanged;

  const RoleSelector({
    super.key,
    this.initialValue,
    required this.onChanged,
  });

  @override
  State<RoleSelector> createState() => _RoleSelectorState();
}

class _RoleSelectorState extends State<RoleSelector> {
  UserRole? _selectedRole;

  final Map<UserRole, Map<String, dynamic>> _roles = {
    UserRole.serviceProvider: {
      'title': "I’m a Service Provider",
      'description': 'I offer services like DJing, performing, hosting, etc.',
      'icon': Icons.mic,
      'iconColor': Colors.deepOrange,
    },
    UserRole.client: {
      'title': "I’m a Client",
      'description': 'I’m looking to hire professionals for events.',
      'icon': Icons.person,
      'iconColor': Colors.blue,
    },
    UserRole.admin: {
      'title': 'I’m the Admin',
      'description': 'I want to hire and offer services.',
      'icon': Icons.sync,
      'iconColor': Colors.grey,
    },
  };

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.initialValue;
  }

  void _showRolePicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return ListView(
          padding: const EdgeInsets.all(16),
          shrinkWrap: true,
          children: _roles.entries.map((entry) {
            final role = entry.key;
            final data = entry.value;
            final isSelected = _selectedRole == role;

            return GestureDetector(
              onTap: () {
                setState(() => _selectedRole = role);
                widget.onChanged(role);
                Navigator.pop(context);
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isSelected ? Theme.of(context).colorScheme.primary.withOpacity(0.1) : Colors.white,
                  border: Border.all(
                    color: isSelected ? Theme.of(context).colorScheme.primary : Colors.grey.shade300,
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(data['icon'], color: data['iconColor'], size: 28),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(data['title'], style: const TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text(data['description']),
                        ],
                      ),
                    ),
                    Icon(
                      isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                      color: isSelected ? Theme.of(context).colorScheme.primary : Colors.grey,
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _roles[_selectedRole];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Select Your Role',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          'Choose an option that best describes your role on the platform.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: _showRolePicker,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade400),
              borderRadius: BorderRadius.circular(12),
              color: Colors.white,
            ),
            child: Row(
              children: [
                Icon(data?['icon'] ?? Icons.arrow_drop_down, color: data?['iconColor'] ?? Colors.grey),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(data?['title'] ?? 'Select Role', style: const TextStyle(fontWeight: FontWeight.bold)),
                      if (data?['description'] != null)
                        Text(
                          data!['description'],
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_drop_down),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
