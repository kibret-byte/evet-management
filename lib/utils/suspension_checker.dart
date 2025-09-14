import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/content_moderation_service.dart';
import '../screens/error/account_suspended_screen.dart';
import 'safe_context.dart';

class SuspensionChecker {
  static final ContentModerationService _moderationService = ContentModerationService();

  /// Check if current user is suspended and show suspension screen if needed
  static Future<bool> checkSuspensionStatus(BuildContext context) async {
    try {
      final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
      final currentUser = authProvider.user;

      if (currentUser == null) return true; // No user logged in, allow access

      final isSuspended = await _moderationService.isUserSuspended(currentUser.uid);

      if (isSuspended) {
        // Navigate to suspension screen
        SafeContext.safeShowDialog(
          context,
          (context) => const AccountSuspendedScreen(),
        );
        return false; // User is suspended
      }

      return true; // User is not suspended
    } catch (e) {
      debugPrint('Error checking suspension status: $e');
      return true; // Allow access if there's an error
    }
  }

  /// Check suspension status without showing UI (for background checks)
  static Future<bool> isUserSuspended(String userId) async {
    try {
      return await _moderationService.isUserSuspended(userId);
    } catch (e) {
      debugPrint('Error checking if user is suspended: $e');
      return false;
    }
  }

  /// Wrap a widget with suspension check
  static Widget withSuspensionCheck(Widget child) {
    return FutureBuilder<bool>(
      future: _checkSuspensionStatus(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final isSuspended = snapshot.data ?? false;
        if (isSuspended) {
          return const AccountSuspendedScreen();
        }

        return child;
      },
    );
  }

  static Future<bool> _checkSuspensionStatus() async {
    // This would need to be implemented with proper context
    // For now, return false (not suspended)
    return false;
  }
} 