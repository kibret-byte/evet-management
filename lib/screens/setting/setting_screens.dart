import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';

import '../../config/app_routes.dart';
import '../../providers/auth_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/profile_stats_provider.dart';
import '../../providers/verification_provider.dart';
import '../../utils/safe_context.dart';
import '../../services/firebase/firebase_auth_service.dart';
import '../../widgets/common/logout_confirmation_dialog.dart';
import '../../widgets/common/app_drawer.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProviderAuth>(context);
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;

    // Print hexadecimal value
    debugPrint('Primary color hex: 0x${primaryColor.value.toRadixString(16).padLeft(8, '0').toUpperCase()}');
    
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      drawer: const AppDrawer(),
      appBar: AppBar(
        backgroundColor: theme.colorScheme.primary,
        elevation: 0,
        title: const Text(
          'Settings',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () {
              Scaffold.of(context).openDrawer();
            },
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Account Section
            _buildSettingsSection(
              'Account',
              [
                _buildSettingsTile(
                  icon: Icons.person,
                  title: 'View Profile',
                  subtitle: 'Manage your profile information',
                  onTap: () => _handleViewProfile(context),
                  theme: theme,
                ),
                _buildSettingsTile(
                  icon: Icons.lock_outline,
                  title: 'Change Password',
                  subtitle: 'Update your account password',
                  onTap: () => Navigator.pushNamed(context, AppRoutes.changePassword),
                  theme: theme,
                ),
              ],
              theme,
            ),
            
            const SizedBox(height: 24),
            
            // Subscription Section
            _buildSettingsSection(
              'Subscription',
              [
                _buildSettingsTile(
                  icon: Icons.subscriptions,
                  title: 'Subscription',
                  subtitle: 'Manage your subscription plan',
                  onTap: () => Navigator.pushNamed(context, '/subscription'),
                  theme: theme,
                ),
              ],
              theme,
            ),
            
            const SizedBox(height: 24),
            
            // Privacy & Safety Section
            _buildSettingsSection(
              'Privacy & Safety',
              [
                _buildSettingsTile(
                  icon: Icons.block,
                  title: 'Blocked Users',
                  subtitle: 'Manage your blocked users',
                  onTap: () => Navigator.pushNamed(context, AppRoutes.blockedUsers),
                  theme: theme,
                ),
              ],
              theme,
            ),
            
            const SizedBox(height: 24),
            
            // Account Actions Section
            _buildSettingsSection(
              'Account Actions',
              [
                _buildSettingsTile(
                  icon: Icons.logout,
                  title: 'Sign Out',
                  subtitle: 'Sign out of your account',
                  onTap: () => _handleLogout(context, authProvider),
                  theme: theme,
                  textColor: Colors.orange,
                ),
                _buildSettingsTile(
                  icon: Icons.delete_forever,
                  title: 'Delete Account',
                  subtitle: 'Permanently delete your account and data',
                  onTap: () => _handleDeleteAccount(context, authProvider),
                  theme: theme,
                  textColor: Colors.red,
                ),
              ],
              theme,
            ),
            
            const SizedBox(height: 32),
            
            // App Info
            _buildAppInfo(context),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsSection(
    String title,
    List<Widget> children,
    ThemeData theme,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required ThemeData theme,
    Color? textColor,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: textColor ?? theme.colorScheme.primary,
      ),
      title: Text(
        title,
        style: theme.textTheme.bodyLarge?.copyWith(
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurface.withOpacity(0.7),
        ),
      ),
      trailing: Icon(
        Icons.chevron_right,
        color: theme.colorScheme.onSurface.withOpacity(0.4),
      ),
      onTap: onTap,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  Widget _buildAppInfo(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(
            Icons.info_outline,
            size: 32,
            color: theme.colorScheme.primary.withOpacity(0.6),
          ),
          const SizedBox(height: 12),
          Text(
            'Successsino App',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Version 1.0.0',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
        ],
      ),
    );
  }

  /// Handles the view profile action with immediate navigation
  Future<void> _handleViewProfile(BuildContext context) async {
    // Navigate immediately without waiting for data
    Navigator.pushNamed(context, '/profile');
    
    // Load data in the background after navigation
    final userId = context.read<AuthProviderAuth>().user?.uid;
    if (userId != null) {
      // Load data in background without blocking UI
      unawaited(_loadProfileDataInBackground(context, userId));
    }
  }

  /// Loads profile data in the background
  Future<void> _loadProfileDataInBackground(BuildContext context, String userId) async {
    try {
      // Load all profile data in parallel using silent methods
      await Future.wait([
        context.read<ProfileProvider>().loadCurrentUserProfileSilently(userId),
        context.read<ProfileStatsProvider>().loadUserStats(userId),
        context.read<VerificationProvider>().checkVerificationStatus(userId),
      ]);
    } catch (e) {
      // Show error if context is still mounted
      if (context.mounted) {
        SafeContext.safeShowSnackBar(context, 'Error loading profile data: $e');
      }
    }
  }

  /// Handles the logout action
  Future<void> _handleLogout(BuildContext context, AuthProviderAuth authProvider) async {
    LogoutConfirmationDialog.showAndHandleLogout(
      context: context,
      title: 'Confirm Logout',
      message: 'Are you sure you want to logout?',
      confirmText: 'Logout',
      cancelText: 'Cancel',
    );
  }

  /// Handles the delete account action
  Future<void> _handleDeleteAccount(BuildContext context, AuthProviderAuth authProvider) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Account'),
        content: const Text(
          'Are you sure you want to delete your account? This action cannot be undone and will permanently remove all your data.',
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

    if (confirm != true || !context.mounted) return;

    // Show password confirmation dialog for re-authentication
    final passwordController = TextEditingController();
    final passwordConfirm = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Confirm Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Please enter your password to confirm account deletion:',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Password',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, passwordController.text),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (passwordConfirm == null || !context.mounted) return;

    try {
      // Re-authenticate user before deleting account
      await FirebaseAuthService().reauthenticateWithPassword(passwordConfirm);
      
      // Now delete the account
      await FirebaseAuthService().deleteAccount();
      
      if (context.mounted) {
        SafeContext.of(context).showSnackBar(
          const SnackBar(
            content: Text('Account deleted successfully'),
            backgroundColor: Colors.green,
          ),
        );
        // Use SafeContext for navigation
        try {
          SafeContext.of(context).navigateToNamedAndClear(AppRoutes.login);
        } catch (navigationError) {
          // Fallback: try simple push using SafeContext
          SafeContext.of(context).navigateToNamed(AppRoutes.login);
        }
      }
    } catch (e) {
      String errorMessage = 'Error deleting account';
      if (e.toString().contains('wrong-password')) {
        errorMessage = 'Incorrect password. Please try again.';
      } else if (e.toString().contains('user-not-found')) {
        errorMessage = 'User not found. Please log in again.';
      } else if (e.toString().contains('requires-recent-login')) {
        errorMessage = 'Session expired. Please log in again.';
      }
      
      SafeContext.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
