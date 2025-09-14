import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../config/app_routes.dart';
import '../../utils/safe_context.dart';

class LogoutConfirmationDialog extends StatelessWidget {
  final String? title;
  final String? message;
  final String? confirmText;
  final String? cancelText;
  final VoidCallback? onLogoutComplete;
  final bool showIcon;

  const LogoutConfirmationDialog({
    super.key,
    this.title,
    this.message,
    this.confirmText,
    this.cancelText,
    this.onLogoutComplete,
    this.showIcon = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      title: Row(
        children: [
          if (showIcon) ...[
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.logout, color: Colors.red, size: 20),
            ),
            const SizedBox(width: 12),
          ],
          Text(
            title ?? 'Sign Out',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
        ],
      ),
      content: Text(
        message ?? 'Are you sure you want to sign out? You will need to sign in again to access your account.',
        style: theme.textTheme.bodyMedium?.copyWith(
          color: Colors.black54,
          height: 1.4,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          style: TextButton.styleFrom(
            foregroundColor: theme.colorScheme.primary,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          ),
          child: Text(
            cancelText ?? 'Cancel',
            style: const TextStyle(
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            elevation: 0,
          ),
          child: Text(
            confirmText ?? 'Sign Out',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  /// Shows the logout confirmation dialog
  static Future<bool?> show({
    required BuildContext context,
    String? title,
    String? message,
    String? confirmText,
    String? cancelText,
    VoidCallback? onLogoutComplete,
    bool showIcon = true,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (context) => LogoutConfirmationDialog(
        title: title,
        message: message,
        confirmText: confirmText,
        cancelText: cancelText,
        onLogoutComplete: onLogoutComplete,
        showIcon: showIcon,
      ),
    );
  }

  /// Shows the logout confirmation dialog and handles the logout process
  static Future<void> showAndHandleLogout({
    required BuildContext context,
    String? title,
    String? message,
    String? confirmText,
    String? cancelText,
    VoidCallback? onLogoutComplete,
    bool showIcon = true,
  }) async {
    final confirmed = await show(
      context: context,
      title: title,
      message: message,
      confirmText: confirmText,
      cancelText: cancelText,
      onLogoutComplete: onLogoutComplete,
      showIcon: showIcon,
    );

    if (confirmed == true && context.mounted) {
      try {
        final authProvider = context.read<AuthProviderAuth>();
        
        // Sign out from Firebase
        await authProvider.signOut();
        
        // Wait a moment for the auth state to update
        await Future.delayed(const Duration(milliseconds: 500));
        
        if (context.mounted) {
          try {
            // Show success message using SafeContext
            SafeContext.of(context).showSnackBar(
              const SnackBar(
                content: Text('Successfully logged out'),
                backgroundColor: Colors.green,
                duration: Duration(seconds: 2),
              ),
            );
            
            // Wait a moment for the message to show
            await Future.delayed(const Duration(milliseconds: 500));
            
            // Use SafeContext for navigation
            try {
              // First close any open dialogs or drawers
              while (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              }
              
              // Wait a moment for the navigation stack to settle
              await Future.delayed(const Duration(milliseconds: 100));
              
              // Then navigate to login using SafeContext
              SafeContext.of(context).navigateToNamedAndClear(AppRoutes.login);
            } catch (navigationError) {
              // Fallback: try simple push using SafeContext
              SafeContext.of(context).navigateToNamed(AppRoutes.login);
            }
          } catch (e) {
            // Fallback: show error message using SafeContext
            SafeContext.of(context).showSnackBar(
              SnackBar(
                content: Text('Navigation error: $e'),
                backgroundColor: Colors.red,
              ),
            );
          }
          onLogoutComplete?.call();
        }
      } catch (e) {
        SafeContext.of(context).showSnackBar(
          SnackBar(
            content: Text('Error signing out: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
} 
