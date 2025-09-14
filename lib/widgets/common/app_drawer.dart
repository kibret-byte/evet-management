import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:final_event/utils/performance_monitor.dart';
import 'package:final_event/utils/memory_optimizer.dart';
import 'package:final_event/utils/safe_context.dart';
import 'package:final_event/features/auth/utils/auth_utils.dart';

import '../../providers/auth_provider.dart';
import '../../models/user_role.dart';
import '../../services/content_moderation_service.dart';
import '../../config/custome_colors.dart';
import 'package:final_event/config/app_routes.dart';
import 'logout_confirmation_dialog.dart';

/// Professional AppDrawer widget with enhanced UI/UX and best practices
/// 
/// Features:
/// - Responsive design with proper theming
/// - Performance optimized with caching
/// - Accessibility compliant
/// - Role-based navigation
/// - Error handling and loading states
/// - Modern visual design
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    PerformanceMonitor().startOperation('app_drawer_build');
    
    return Consumer<AuthProviderAuth>(
      builder: (context, authProvider, child) {
        try {
          // Use optimized helpers to reduce repeated calls
          final currentUserId = OptimizedAuthHelper.getCurrentUserId(context);
          final userRole = UserRoleHelper.getUserRole(context);
          final theme = Theme.of(context);
          final customColors = theme.extension<CustomColors>();

          final drawer = Drawer(
            backgroundColor: theme.colorScheme.surface,
            elevation: 8,
            child: _AppDrawerContent(
              currentUserId: currentUserId,
              userRole: userRole,
              authProvider: authProvider,
              customColors: customColors,
            ),
          );
          
          PerformanceMonitor().endOperation('app_drawer_build');
          return drawer;
        } catch (e) {
          debugPrint('Error building app drawer: $e');
          return Drawer(
            child: Container(
              color: Theme.of(context).colorScheme.surface,
              child: const Center(
                child: Text('Error loading drawer'),
              ),
            ),
          );
        }
      },
    );
  }
}

/// Main drawer content widget with proper state management
class _AppDrawerContent extends StatelessWidget {
  final String? currentUserId;
  final UserRole? userRole;
  final AuthProviderAuth authProvider;
  final CustomColors? customColors;

  const _AppDrawerContent({
    required this.currentUserId,
    required this.userRole,
    required this.authProvider,
    required this.customColors,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: EdgeInsets.zero,
        shrinkWrap: true,
        physics: const ClampingScrollPhysics(),
        children: [
          _DrawerHeaderWidget(currentUserId: currentUserId),
          const SizedBox(height: 8),
          _NavigationSection(
            userRole: userRole, 
            currentUserId: currentUserId,
            customColors: customColors,
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, thickness: 1),
          const SizedBox(height: 4),
          _LogoutSection(authProvider: authProvider),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

/// Professional drawer header with user information
class _DrawerHeaderWidget extends StatelessWidget {
  final String? currentUserId;

  const _DrawerHeaderWidget({required this.currentUserId});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final customColors = theme.extension<CustomColors>();
    final cacheKey = 'user_data_$currentUserId';
    final cachedUserData = MemoryOptimizer().getCachedObject(cacheKey) as Map<String, dynamic>?;
    
    if (cachedUserData != null) {
      return _buildHeader(context, cachedUserData, theme, customColors);
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildErrorHeader(context, theme);
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingHeader(context, theme);
        }

        final data = snapshot.data?.data() as Map<String, dynamic>?;
        final displayName = data?['displayName'] ?? data?['firstName'] ?? 'User';
        final email = data?['email'] ?? 'user@example.com';
        final profileImageUrl = data?['profileImageUrl'];
        final userRole = data?['role'] ?? 'user';
          
        // Cache the user data
        MemoryOptimizer().cacheObject(cacheKey, {
          'displayName': displayName,
          'email': email,
          'profileImageUrl': profileImageUrl,
          'role': userRole,
        }, timeout: const Duration(minutes: 10));

        return _buildHeader(context, {
          'displayName': displayName,
          'email': email,
          'profileImageUrl': profileImageUrl,
          'role': userRole,
        }, theme, customColors);
      },
    );
  }

  Widget _buildHeader(BuildContext context, Map<String, dynamic> userData, ThemeData theme, CustomColors? customColors) {
    final displayName = userData['displayName'] as String? ?? 'User';
    final email = userData['email'] as String? ?? 'user@example.com';
    final profileImageUrl = userData['profileImageUrl'] as String?;
    final userRole = userData['role'] as String? ?? 'user';
    
    // Get screen size for responsive design
    final screenSize = MediaQuery.of(context).size;
    final isSmallScreen = screenSize.width < 400;
    
    return Container(
      // Use flexible height instead of fixed
      constraints: BoxConstraints(
        minHeight: 180,
        maxHeight: isSmallScreen ? 220 : 200,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary,
            theme.colorScheme.primary.withOpacity(0.8),
            theme.colorScheme.primary.withOpacity(0.6),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ProfileAvatar(
                    displayName: displayName,
                    profileImageUrl: profileImageUrl,
                    theme: theme,
                    userRole: userRole,
                    customColors: customColors,
                    isSmallScreen: isSmallScreen,
                  ),
                  SizedBox(width: isSmallScreen ? 12 : 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Text widget with proper constraints
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: isSmallScreen ? 60 : 80,
                          ),
                          child: Tooltip(
                            message: displayName.length > 20 ? displayName : '',
                            child: Text(
                              displayName.length > 20 ? '${displayName.substring(0, 20)}...' : displayName,
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: theme.colorScheme.onPrimary,
                                fontWeight: FontWeight.bold,
                                fontSize: isSmallScreen ? 18 : 20,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 2,
                              softWrap: true,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          email,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onPrimary.withOpacity(0.9),
                            fontSize: isSmallScreen ? 12 : 14,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: isSmallScreen ? 8 : 12, 
                            vertical: 4
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.onPrimary.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            userRole.toUpperCase(),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: isSmallScreen ? 10 : 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorHeader(BuildContext context, ThemeData theme) {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.error,
            theme.colorScheme.error.withOpacity(0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: theme.colorScheme.onError.withOpacity(0.2),
                    child: Icon(
                      Icons.error_outline,
                      color: theme.colorScheme.onError,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Error Loading Profile',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: theme.colorScheme.onError,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Please try again later',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onError.withOpacity(0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingHeader(BuildContext context, ThemeData theme) {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary,
            theme.colorScheme.primary.withOpacity(0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: theme.colorScheme.onPrimary.withOpacity(0.2),
                    child: CircularProgressIndicator(
                      color: theme.colorScheme.onPrimary,
                      strokeWidth: 2,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Loading...',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: theme.colorScheme.onPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Please wait',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onPrimary.withOpacity(0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Enhanced profile avatar widget
class _ProfileAvatar extends StatelessWidget {
  final String displayName;
  final String? profileImageUrl;
  final ThemeData theme;
  final String userRole;
  final CustomColors? customColors;
  final bool isSmallScreen;

  const _ProfileAvatar({
    required this.displayName,
    required this.profileImageUrl,
    required this.theme,
    required this.userRole,
    required this.customColors,
    this.isSmallScreen = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: CircleAvatar(
        radius: isSmallScreen ? 28 : 35,
        backgroundColor: _getRoleColor(userRole, customColors),
        backgroundImage: profileImageUrl != null 
            ? NetworkImage(profileImageUrl!) 
            : null,
        child: profileImageUrl == null
            ? Text(
                displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U',
                style: TextStyle(
                  color: theme.colorScheme.onPrimary,
                  fontSize: isSmallScreen ? 22 : 28,
                  fontWeight: FontWeight.bold,
                ),
              )
            : null,
      ),
    );
  }

  Color _getRoleColor(String role, CustomColors? customColors) {
    switch (role.toLowerCase()) {
      case 'admin':
        return customColors?.adminColor ?? theme.colorScheme.error;
      case 'organizer':
        return customColors?.organizerColor ?? theme.colorScheme.primary;
      case 'artist':
        return customColors?.artistColor ?? const Color(0xFF8E24AA);
      case 'serviceprovider':
        return customColors?.artistColor ?? const Color(0xFF8E24AA);
      default:
        return customColors?.userColor ?? theme.colorScheme.secondary;
    }
  }
}

/// Navigation section with role-based menu items
class _NavigationSection extends StatelessWidget {
  final UserRole? userRole;
  final String? currentUserId;
  final CustomColors? customColors;

  const _NavigationSection({
    required this.userRole,
    required this.currentUserId,
    required this.customColors,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final navigationItems = _getNavigationItems(context, userRole, theme, customColors);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: navigationItems.map((item) => item).toList(),
    );
  }

  List<Widget> _getNavigationItems(BuildContext context, UserRole? userRole, ThemeData theme, CustomColors? customColors) {
    switch (userRole) {
      case UserRole.admin:
        return _getAdminNavigationItems(context, theme, customColors);
      case UserRole.serviceProvider:
        return _getServiceProviderNavigationItems(context, theme, customColors);
      case UserRole.client:
      default:
        return _getClientNavigationItems(context, theme, customColors);
    }
  }

  List<Widget> _getAdminNavigationItems(BuildContext context, ThemeData theme, CustomColors? customColors) {
    return [
      _NavigationItem(
        icon: Icons.dashboard,
        title: 'Dashboard',
        onTap: () => _navigateTo(context, AppRoutes.adminDashboard),
        theme: theme,
        customColors: customColors,
      ),
      _NotificationItem(
        icon: Icons.notifications,
        title: 'Notifications',
        onTap: () => _navigateTo(context, AppRoutes.notifications),
        theme: theme,
        currentUserId: currentUserId,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.people,
        title: 'User Management',
        onTap: () => _navigateTo(context, AppRoutes.userManagement),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.event,
        title: 'Event Management',
        onTap: () => _navigateTo(context, AppRoutes.adminEventManagement),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.add_circle,
        title: 'Create Event',
        onTap: () => _navigateTo(context, AppRoutes.adminCreateEvent),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.verified_user,
        title: 'Verifications',
        onTap: () => _navigateTo(context, AppRoutes.verificationRequests),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.assessment,
        title: 'Reports',
        onTap: () => _navigateTo(context, AppRoutes.reports),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.analytics,
        title: 'Performance Dashboard',
        onTap: () => _navigateTo(context, AppRoutes.performanceDashboard),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.shield,
        title: 'Content Moderation & Safety',
        onTap: () => _navigateTo(context, AppRoutes.contentModeration),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.person_off,
        title: 'Deactivated Users',
        onTap: () => _navigateTo(context, AppRoutes.deactivatedUsers),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.account_circle,
        title: 'Account Management',
        onTap: () => _navigateTo(context, AppRoutes.accountManagement),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.edit,
        title: 'Edit Admin Profile',
        onTap: () => _navigateTo(context, AppRoutes.editAdminProfile),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.history,
        title: 'Activity Log',
        onTap: () => _navigateTo(context, AppRoutes.activityLog),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.block,
        title: 'Blocked Users',
        onTap: () => _navigateTo(context, AppRoutes.blockedUsers),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.broadcast_on_personal,
        title: 'Broadcasts',
        onTap: () => _navigateTo(context, AppRoutes.broadcastList),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.group,
        title: 'Groups',
        onTap: () => _navigateTo(context, AppRoutes.groupList),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.chat,
        title: 'Chats',
        onTap: () => _navigateTo(context, AppRoutes.chatList),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.people,
        title: 'All Users',
        onTap: () => _navigateTo(context, AppRoutes.allUsers),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.settings,
        title: 'Settings',
        onTap: () => _navigateTo(context, AppRoutes.setting),
        theme: theme,
        customColors: customColors,
      ),
    ];
  }

  List<Widget> _getServiceProviderNavigationItems(BuildContext context, ThemeData theme, CustomColors? customColors) {
    return [
      _NavigationItem(
        icon: Icons.dashboard,
        title: 'Dashboard',
        onTap: () => _navigateTo(context, AppRoutes.artistDashboard),
        theme: theme,
        customColors: customColors,
      ),
      _NotificationItem(
        icon: Icons.notifications,
        title: 'Notifications',
        onTap: () => _navigateTo(context, AppRoutes.notifications),
        theme: theme,
        currentUserId: currentUserId,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.person,
        title: 'Profile',
        onTap: () => _navigateTo(context, AppRoutes.profile),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.edit,
        title: 'Edit Profile',
        onTap: () => _navigateTo(context, AppRoutes.editProfile),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.event,
        title: 'My Events',
        onTap: () => _navigateTo(context, AppRoutes.events),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.add_circle,
        title: 'Create Event',
        onTap: () => _navigateTo(context, AppRoutes.createEvent),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.calendar_month,
        title: 'Calendar',
        onTap: () => _navigateTo(context, AppRoutes.artistCalendar),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.verified_user,
        title: 'Verification',
        onTap: () => _navigateTo(context, AppRoutes.verificationRequest),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.people,
        title: 'Artists',
        onTap: () => _navigateTo(context, AppRoutes.allUsers),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.chat,
        title: 'Chats',
        onTap: () => _navigateTo(context, AppRoutes.chatList),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.group,
        title: 'Groups',
        onTap: () => _navigateTo(context, AppRoutes.groupList),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.card_membership,
        title: 'Subscription',
        onTap: () => _navigateTo(context, AppRoutes.subscription),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.settings,
        title: 'Settings',
        onTap: () => _navigateTo(context, AppRoutes.setting),
        theme: theme,
        customColors: customColors,
      ),
    ];
  }

  List<Widget> _getClientNavigationItems(BuildContext context, ThemeData theme, CustomColors? customColors) {
    return [
      _NavigationItem(
        icon: Icons.event,
        title: 'Events',
        onTap: () => _navigateTo(context, AppRoutes.events),
        theme: theme,
        customColors: customColors,
      ),
      _NotificationItem(
        icon: Icons.notifications,
        title: 'Notifications',
        onTap: () => _navigateTo(context, AppRoutes.notifications),
        theme: theme,
        currentUserId: currentUserId,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.chat,
        title: 'Chats',
        onTap: () => _navigateTo(context, AppRoutes.chatList),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.people,
        title: 'Users',
        onTap: () => _navigateTo(context, AppRoutes.allUsers),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.person,
        title: 'Profile',
        onTap: () => _navigateTo(context, AppRoutes.profile),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.card_membership,
        title: 'Subscription',
        onTap: () => _navigateTo(context, AppRoutes.subscription),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.group,
        title: 'Groups',
        onTap: () => _navigateTo(context, AppRoutes.groupList),
        theme: theme,
        customColors: customColors,
      ),
      _NavigationItem(
        icon: Icons.settings,
        title: 'Settings',
        onTap: () => _navigateTo(context, AppRoutes.setting),
        theme: theme,
        customColors: customColors,
      ),
    ];
  }

  void _navigateTo(BuildContext context, String route) {
    SafeContext.of(context).pop(); // Close drawer
    SafeContext.of(context).navigateToNamed(route);
  }
}

/// Individual navigation item widget with enhanced styling
class _NavigationItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final ThemeData theme;
  final CustomColors? customColors;

  const _NavigationItem({
    required this.icon,
    required this.title,
    required this.onTap,
    required this.theme,
    required this.customColors,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        icon,
        color: theme.colorScheme.primary,
        size: 22,
      ),
      title: Text(
        title,
        style: theme.textTheme.bodyLarge?.copyWith(
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.onSurface,
          fontSize: 15,
        ),
      ),
      onTap: onTap,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      hoverColor: theme.colorScheme.primary.withOpacity(0.08),
      selectedTileColor: theme.colorScheme.primary.withOpacity(0.05),
      tileColor: Colors.transparent,
      dense: true,
    );
  }
}

/// Enhanced logout section widget
class _LogoutSection extends StatelessWidget {
  final AuthProviderAuth authProvider;

  const _LogoutSection({required this.authProvider});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return ListTile(
      leading: Icon(
        Icons.logout_rounded,
        color: theme.colorScheme.error,
        size: 22,
      ),
      title: Text(
        'Sign Out',
        style: theme.textTheme.bodyLarge?.copyWith(
          color: theme.colorScheme.error,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
      onTap: () => _showLogoutDialog(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      hoverColor: theme.colorScheme.error.withOpacity(0.08),
      tileColor: Colors.transparent,
      dense: true,
    );
  }

  void _showLogoutDialog(BuildContext context) {
    LogoutConfirmationDialog.showAndHandleLogout(
      context: context,
      title: 'Sign Out',
      message: 'Are you sure you want to sign out?',
      confirmText: 'Sign Out',
      cancelText: 'Cancel',
      onLogoutComplete: () {
        // Navigation will be handled by the logout dialog
      },
    );
  }
}

/// Enhanced notification item widget with badge for unread count
class _NotificationItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final ThemeData theme;
  final String? currentUserId;
  final CustomColors? customColors;

  const _NotificationItem({
    required this.icon,
    required this.title,
    required this.onTap,
    required this.theme,
    required this.currentUserId,
    required this.customColors,
  });

  @override
  Widget build(BuildContext context) {
    if (currentUserId == null) {
      return _NavigationItem(
        icon: icon,
        title: title,
        onTap: onTap,
        theme: theme,
        customColors: customColors,
      );
    }

    return StreamBuilder<int>(
      stream: ContentModerationService().getUnreadNotificationCount(currentUserId!),
      builder: (context, snapshot) {
        final unreadCount = snapshot.data ?? 0;
        
        return ListTile(
          leading: Stack(
            children: [
              Icon(
                icon,
                color: theme.colorScheme.primary,
                size: 22,
              ),
              if (unreadCount > 0)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.error,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: theme.colorScheme.surface,
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: theme.colorScheme.error.withOpacity(0.3),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 20,
                      minHeight: 20,
                    ),
                    child: Text(
                      unreadCount > 99 ? '99+' : unreadCount.toString(),
                      style: TextStyle(
                        color: theme.colorScheme.onError,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          title: Text(
            title,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
              fontSize: 15,
            ),
          ),
          onTap: onTap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          hoverColor: theme.colorScheme.primary.withOpacity(0.08),
          selectedTileColor: theme.colorScheme.primary.withOpacity(0.05),
          tileColor: Colors.transparent,
          dense: true,
        );
      },
    );
  }
}
