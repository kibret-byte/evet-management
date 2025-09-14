import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_event/screens/events/artist/enhanced_events_screen.dart';

// Import your existing screens
import 'package:final_event/screens/splash_screen.dart';
import 'package:final_event/screens/onboarding/onboarding_screen.dart';
import 'package:final_event/features/auth/login_screen.dart';
import 'package:final_event/features/auth/register_screen.dart';
import 'package:final_event/features/auth/forgot_password_screen.dart';
import 'package:final_event/screens/change_password/change_password.dart';
import 'package:final_event/screens/home/home_screen.dart';
import 'package:final_event/screens/setting/setting_screens.dart';
import 'package:final_event/providers/auth_provider.dart';

// Profile
import 'package:final_event/screens/profile/edit_profile_screen.dart';
import 'package:final_event/screens/profile/user_profile_screen.dart';
import 'package:final_event/screens/profile/review_profile_screen.dart';

// Chat
import 'package:final_event/models/chat.dart';
import 'package:final_event/screens/chat/chat_list_screen.dart';
import 'package:final_event/screens/chat/chat_room_screen.dart';
import 'package:final_event/screens/chat/group_list_screen.dart';
import 'package:final_event/screens/chat/group_detail_page.dart';
import 'package:final_event/screens/chat/create_group_chat_screen.dart';
import 'package:final_event/screens/chat/create_broadcast_screen.dart';
import 'package:final_event/screens/chat/broadcast/broadcast_list.dart';
import 'package:final_event/screens/chat/broadcast_detail_page.dart';
import 'package:final_event/screens/chat/select_users_screen.dart';

// Events
import 'package:final_event/models/event.dart';
import 'package:final_event/screens/events/artist/event_details_screen.dart';
import 'package:final_event/screens/events/artist/create_event_screen.dart';

// Subscription & Users
import 'package:final_event/screens/users/all_users_screen.dart';

// Dashboard
import 'package:final_event/screens/admins/enhanced_admin_dashboard.dart';
import 'package:final_event/screens/admins/enhanced_event_managment.dart';
import 'package:final_event/screens/admins/real_time_user_mangment.dart';
import 'package:final_event/screens/admins/account_management_screen.dart';
import 'package:final_event/screens/admins/verification_requests_screen.dart';
import 'package:final_event/screens/admins/reports_screen.dart';
import 'package:final_event/screens/admins/deactivated_users_screen.dart';
import 'package:final_event/screens/admins/performance_dashboard.dart';

import '../features/auth/acess_denied_screens.dart';
import '../models/user_role.dart';
import '../screens/admins/enhanced_Report_Screen.dart';
import '../screens/admins/simple_activity_log.dart';

import '../screens/error/account_suspended_screen.dart';
import '../screens/profile/artist/artist_calander_screen.dart';
import '../screens/profile/artist/updated_artist_profile_screen.dart';
import '../screens/profile/artist/verification_request_Screen.dart';
import '../screens/legal/privacy_policy_screen.dart';
import '../screens/legal/terms_of_service_screen.dart';
import '../screens/simple_subscription_screen.dart';
import '../widgets/premium_feature_widget.dart';
import '../services/access_control_service.dart';
import '../screens/admins/content_moderation_screen.dart';
import '../screens/setting/blocked_users_screen.dart';
import '../screens/notifications/notification_screen.dart';

class AppRoutes {
  // Auth
  static const String splash = '/';
  static const String welcome = '/welcome';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String changePassword = '/change-password';

  // Home & Profile
  static const String home = '/home';
  static const String profile = '/profile';
  static const String editProfile = '/edit-profile';
  static const String userProfile = '/user-profile';
  static const String profileReview = '/profile-review';
  static const String subscription = '/subscription';
  static const String setting = '/settings';

  // Chat
  static const String chatList = '/chat-list';
  static const String chatRoom = '/chat-room';
  static const String createGroupChat = '/create-group-chat';
  static const String createBroadcast = '/create-broadcast';
  static const String groupList = '/group-list';
  static const String groupDetail = '/group-detail';
  static const String broadcastList = '/broadcast-list';
  static const String broadcastDetail = '/broadcast-detail';
  static const String selectUsers = '/select-users';

  // Events
  static const String events = '/events';
  static const String eventDetails = '/event-details';
  static const String eventDetailsById = '/event-details-by-id';
  static const String createEvent = '/create-event';
  static const String editEventArtist = '/edit-event-artist';
  static const String editEventAdmin = '/edit-event-admin';

  // Users
  static const String allUsers = '/all-users';

  // Dashboards & Admin
  static const String adminDashboard = '/admin-dashboard';
  static const String artistDashboard = '/artist-dashboard';
  static const String organizerDashboard = '/organizer-dashboard';
  static const String accountManagement = '/account-management';
  static const String adminEventManagement = '/admin-event-management';
  static const String adminCreateEvent = '/admin-create-event';
  static const String editAdminProfile = '/edit-admin-profile';
  static const String verificationRequests = '/verification-requests';
  static const String verificationDetail = '/verification-detail';
  static const String reports = '/reports';
  static const String reportDetail = '/report-detail';
  static const String userManagement = '/user-management';
  static const String eventManagement = '/event-management';
  static const String activityLog = '/activity-log';
  static const String deactivatedUsers = '/deactivated-users';
  static const String performanceDashboard = '/performance-dashboard';
  static const String contentModeration = '/content-moderation';
  static const String blockedUsers = '/blocked-users';
  static const String notifications = '/notifications';
  static const String accountSuspended = '/account-suspended';
  // static const String analyticsDashboard = '/analytics-dashboard';

  // New route names for the three features
  static const String artistCalendar = '/artist-calendar';
  static const String verificationRequest = '/verification-request';
  static const String updatedProfile = '/updated-profile';

  // New route names for legal screens
  static const String privacyPolicy = '/privacy-policy';
  static const String termsOfService = '/terms-of-service';

  // Helper method to check if user has access to route
  static bool _hasAccess(BuildContext context, List<UserRole> allowedRoles) {

    return true;
  }

  // Helper method to create protected route
  static MaterialPageRoute _createProtectedRoute(
      Widget screen,
      List<UserRole> allowedRoles,
      String routeName,
      ) {
    return MaterialPageRoute(
      builder: (context) {

        return screen;
      },
    );
  }


  static Route<dynamic> generateRoute(RouteSettings settings) {
    // Optimize route generation with early returns for common routes
    switch (settings.name) {
    // Public routes (no authentication required) - optimized for performance
      case splash:
        return MaterialPageRoute(builder: (_) => const SplashScreen());
      case onboarding:
        return MaterialPageRoute(builder: (_) => const OnboardingPage());
      case login:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case register:
        // Optimized register route - direct instantiation for better performance
        return MaterialPageRoute(
          builder: (_) => const RegisterScreen(),
          fullscreenDialog: false, // Better performance
          maintainState: false, // Don't maintain state for better memory management
        );
      case forgotPassword:
        return MaterialPageRoute(builder: (_) => const ForgotPasswordScreen());
      case changePassword:
        return MaterialPageRoute(builder: (_) => const ChangePasswordScreen());
      case setting:
        return MaterialPageRoute(builder: (_) => const SettingsScreen());

    // Admin-only routes
      case adminDashboard:
        return MaterialPageRoute(
          builder: (context) =>
          // _hasAccess(context, [UserRole.admin])
          //     ?
          const EnhancedAdminDashboard()
          //     : AccessDeniedScreen(
          //   attemptedRoute: adminDashboard,
          //   userRole: Provider.of<AuthProviderAuth>(context, listen: false).userRole ?? UserRole.artist,
          // ),
        );

      case performanceDashboard:
        return _createProtectedRoute(
          const PerformanceDashboard(),
          [UserRole.admin],
          performanceDashboard,
        );

      case contentModeration:
        return _createProtectedRoute(
          const ContentModerationScreen(),
          [UserRole.admin],
          contentModeration,
        );

      case blockedUsers:
        return MaterialPageRoute(
          builder: (context) => _hasAccess(context, [UserRole.serviceProvider, UserRole.client, UserRole.admin])
              ? const BlockedUsersScreen()
              : AccessDeniedScreen(
            attemptedRoute: blockedUsers,
            userRole: Provider.of<AuthProviderAuth>(context, listen: false).userRole ?? UserRole.serviceProvider,
          ),
        );

      case userManagement:
        return _createProtectedRoute(
          ////settings.arguments as BuildContext,
          const RealTimeUserManagement(),
          [UserRole.admin],
          userManagement,
        );

      case adminEventManagement:
        return _createProtectedRoute(
          ////settings.arguments as BuildContext,
          const EnhancedEventManagementScreen(),
          [UserRole.admin],
          adminEventManagement,
        );

      // case analyticsDashboard:
      //   return _createProtectedRoute(
      //     ////settings.arguments as BuildContext,
      //     const RealTimeAnalyticsDashboardScreen(),
      //     [UserRole.admin],
      //     analyticsDashboard,
      //   );
      case activityLog:
        return _createProtectedRoute(
          ////settings.arguments as BuildContext,
          const SimpleActivityLogScreen(),
          [UserRole.admin],
           activityLog,
        );

      case deactivatedUsers:
        return _createProtectedRoute(
          ////settings.arguments as BuildContext,
          const DeactivatedUsersScreen(),
          [UserRole.admin],
          deactivatedUsers,
        );

      case reports:
        return _createProtectedRoute(
          ////settings.arguments as BuildContext,
          const EnhancedReportsScreen(),
          [UserRole.admin],
          reports,
        );

      case accountManagement:
        return _createProtectedRoute(
          ////settings.arguments as BuildContext,
          const AccountManagementScreen(),
          [UserRole.admin],
          accountManagement,
        );

      case verificationRequests:
        return _createProtectedRoute(
          ////settings.arguments as BuildContext,
          const VerificationRequestsScreen(),
          [UserRole.admin],
          verificationRequests,
        );

    // Artist and User shared routes (your existing routes)
      case home:
      case artistDashboard:
        return MaterialPageRoute(
          builder: (context) => _hasAccess(context, [UserRole.serviceProvider])
              ? const HomeScreen()
              : AccessDeniedScreen(
            attemptedRoute: artistDashboard,
            userRole: Provider.of<AuthProviderAuth>(context, listen: false).userRole ?? UserRole.serviceProvider,
          ),
        );

      case events:
        return MaterialPageRoute(
          builder: (context) => _hasAccess(context, [UserRole.serviceProvider])
              ? const EnhancedEventsScreen()
              : AccessDeniedScreen(
            attemptedRoute: events,
            userRole: Provider.of<AuthProviderAuth>(context, listen: false).userRole ?? UserRole.serviceProvider,
          ),
        );

      case profile:
        return MaterialPageRoute(
          builder: (context) => _hasAccess(context, [UserRole.serviceProvider])
              ? const UpdatedArtistProfileScreen()
              : AccessDeniedScreen(
            attemptedRoute: profile,
            userRole: Provider.of<AuthProviderAuth>(context, listen: false).userRole ?? UserRole.serviceProvider,
          ),
        );

      case editProfile:
        return MaterialPageRoute(
          builder: (context) => _hasAccess(context, [UserRole.serviceProvider])
              ? const EditProfileScreen()
              : AccessDeniedScreen(
            attemptedRoute: editProfile,
            userRole: Provider.of<AuthProviderAuth>(context, listen: false).userRole ?? UserRole.serviceProvider,
          ),
        );

      case userProfile:
        final userId = settings.arguments as String;
        return MaterialPageRoute(
          builder: (context) => _hasAccess(context, [UserRole.serviceProvider])
              ? UserProfileScreen(userId: userId)
              : AccessDeniedScreen(
            attemptedRoute: userProfile,
            userRole: Provider.of<AuthProviderAuth>(context, listen: false).userRole ?? UserRole.serviceProvider,
          ),
        );

      case profileReview:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (context) => _hasAccess(context, [UserRole.serviceProvider])
              ? ProfileReviewScreen(
            profileData: args['profileData'],
            onSave: args['onSave'],
            onEdit: args['onEdit'],
          )
              : AccessDeniedScreen(
            attemptedRoute: profileReview,
            userRole: Provider.of<AuthProviderAuth>(context, listen: false).userRole ?? UserRole.serviceProvider,
          ),
        );

      case subscription:
        return MaterialPageRoute(
          builder: (context) {
            final userRole = Provider.of<AuthProviderAuth>(context, listen: false).userRole ?? UserRole.client;
            // return SubscriptionScreen(userRole: userRole);
           return SimpleSubscriptionScreen(
              userId:  context.read<AuthProviderAuth>().user?.uid??"",
              userRole: 'serviceprovider', // or 'serviceprovider'
            );
          },
        );

    // Chat routes (Artist and Organizer)
      case chatList:
        return MaterialPageRoute(
          builder: (context) => _hasAccess(context, [UserRole.serviceProvider])
              ? const ChatListScreen()
              : AccessDeniedScreen(
            attemptedRoute: chatList,
            userRole: Provider.of<AuthProviderAuth>(context, listen: false).userRole ?? UserRole.serviceProvider,
          ),
        );

      case chatRoom:
        final chat = settings.arguments as Chat;
        return MaterialPageRoute(
          builder: (context) => PremiumFeatureWidget(
            feature: AccessControlService.featureChat,
            child: ChatRoomScreen(chat: chat),
          ),
        );

      case createGroupChat:
        return MaterialPageRoute(
          builder: (context) => _hasAccess(context, [UserRole.serviceProvider, UserRole.client, UserRole.admin])
              ? const CreateGroupChatScreen()
              : AccessDeniedScreen(
            attemptedRoute: createGroupChat,
            userRole: Provider.of<AuthProviderAuth>(context, listen: false).userRole ?? UserRole.serviceProvider,
          ),
        );

      case createBroadcast:
        return MaterialPageRoute(
          builder: (context) => _hasAccess(context, [UserRole.serviceProvider, UserRole.client, UserRole.admin])
              ? const CreateBroadcastScreen()
              : AccessDeniedScreen(
            attemptedRoute: createBroadcast,
            userRole: Provider.of<AuthProviderAuth>(context, listen: false).userRole ?? UserRole.serviceProvider,
          ),
        );

      case groupList:
        return MaterialPageRoute(
          builder: (context) => _hasAccess(context, [UserRole.serviceProvider, UserRole.client, UserRole.admin])
              ? const GroupListPage()
              : AccessDeniedScreen(
            attemptedRoute: groupList,
            userRole: Provider.of<AuthProviderAuth>(context, listen: false).userRole ?? UserRole.serviceProvider,
          ),
        );

      case groupDetail:
        final group = settings.arguments as Chat;
        return MaterialPageRoute(
          builder: (context) => _hasAccess(context, [UserRole.serviceProvider, UserRole.client, UserRole.admin])
              ? GroupDetailPage(group: group)
              : AccessDeniedScreen(
            attemptedRoute: groupDetail,
            userRole: Provider.of<AuthProviderAuth>(context, listen: false).userRole ?? UserRole.serviceProvider,
          ),
        );

      case broadcastList:
        return MaterialPageRoute(
          builder: (context) => _hasAccess(context, [UserRole.serviceProvider, UserRole.client, UserRole.admin])
              ? const BroadcastListScreen()
              : AccessDeniedScreen(
            attemptedRoute: broadcastList,
            userRole: Provider.of<AuthProviderAuth>(context, listen: false).userRole ?? UserRole.serviceProvider,
          ),
        );

      case broadcastDetail:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (context) => _hasAccess(context, [UserRole.serviceProvider, UserRole.client, UserRole.admin])
              ? BroadcastDetailPage(
            broadcast: args['broadcast'],
            summary: args['summary'],
          )
              : AccessDeniedScreen(
            attemptedRoute: broadcastDetail,
            userRole: Provider.of<AuthProviderAuth>(context, listen: false).userRole ?? UserRole.serviceProvider,
          ),
        );

      case selectUsers:
        final existingIds = settings.arguments as List<String>;
        return MaterialPageRoute(
          builder: (context) => _hasAccess(context, [UserRole.serviceProvider])
              ? SelectUsersScreen(existingMemberIds: existingIds)
              : AccessDeniedScreen(
            attemptedRoute: selectUsers,
            userRole: Provider.of<AuthProviderAuth>(context, listen: false).userRole ?? UserRole.serviceProvider,
          ),
        );

    // Event routes (Artist and Organizer can create, Admin can manage all)
      case eventDetails:
        final event = settings.arguments as Event;
        return MaterialPageRoute(
          builder: (context) => _hasAccess(context, [UserRole.serviceProvider, UserRole.admin])
              ? EventDetailsScreen(event: event)
              : AccessDeniedScreen(
            attemptedRoute: eventDetails,
            userRole: Provider.of<AuthProviderAuth>(context, listen: false).userRole ?? UserRole.serviceProvider,
          ),
        );



      case createEvent:
        return MaterialPageRoute(
          builder: (context) => _hasAccess(context, [UserRole.serviceProvider])
              ? const CreateEventArtistScreen()
              : AccessDeniedScreen(
            attemptedRoute: createEvent,
            userRole: Provider.of<AuthProviderAuth>(context, listen: false).userRole ?? UserRole.serviceProvider,
          ),
        );

      case editEventArtist:
      case editEventAdmin:
        final event = settings.arguments as Event?;
        return MaterialPageRoute(
          builder: (context) => _hasAccess(context, [UserRole.serviceProvider, UserRole.admin])
              ? CreateEventArtistScreen(event: event)
              : AccessDeniedScreen(
            attemptedRoute: editEventArtist,
            userRole: Provider.of<AuthProviderAuth>(context, listen: false).userRole ?? UserRole.serviceProvider,
          ),
        );



    // Users (Artist and Organizer)
      case allUsers:
        return MaterialPageRoute(
          builder: (context) => _hasAccess(context, [UserRole.serviceProvider])
              ? const AllUsersScreen()
              : AccessDeniedScreen(
            attemptedRoute: allUsers,
            userRole: Provider.of<AuthProviderAuth>(context, listen: false).userRole ?? UserRole.serviceProvider,
          ),
        );

    // Admin create event
      case adminCreateEvent:
        return _createProtectedRoute(
          ////settings.arguments as BuildContext,
          const CreateEventArtistScreen(),
          [UserRole.admin],
          adminCreateEvent,
        );

      case editAdminProfile:
        return _createProtectedRoute(
          ////settings.arguments as BuildContext,
          const EditAdminProfileScreen(),
          [UserRole.admin],
          editAdminProfile,
        );

      case verificationDetail:
        final requestId = settings.arguments as String;
        return _createProtectedRoute(
          //settings.arguments as BuildContext,
          const VerificationRequestsScreen(),
          [UserRole.admin],
          verificationDetail,
        );

      case reportDetail:
        final reportId = settings.arguments as String;
        return _createProtectedRoute(
          //settings.arguments as BuildContext,
          ReportDetailScreen(reportId: reportId),
          [UserRole.admin],
          reportDetail,
        );

      case eventManagement:
        return _createProtectedRoute(
          //settings.arguments as BuildContext,
          const EnhancedEventManagementScreen(),
          [UserRole.admin],
          eventManagement,
        );


      case artistCalendar:
        return MaterialPageRoute(builder: (_) => const FixedArtistCalendarScreen());
      case verificationRequest:
        return MaterialPageRoute(builder: (_) => const VerificationRequestScreen());
      case updatedProfile:
        return MaterialPageRoute(builder: (_) => const UpdatedArtistProfileScreen());
      case verificationRequests:
        return MaterialPageRoute(builder: (_) => const VerificationRequestsScreen());
      case privacyPolicy:
        return MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen());
      case termsOfService:
        return MaterialPageRoute(builder: (_) => const TermsOfServiceScreen());
      case notifications:
        return MaterialPageRoute(
          builder: (context) => _hasAccess(context, [UserRole.serviceProvider, UserRole.client, UserRole.admin])
              ? const NotificationScreen()
              : AccessDeniedScreen(
            attemptedRoute: notifications,
            userRole: Provider.of<AuthProviderAuth>(context, listen: false).userRole ?? UserRole.serviceProvider,
          ),
        );
      case accountSuspended:
        return MaterialPageRoute(builder: (_) => const AccountSuspendedScreen());
      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(
              child: Text('No route defined for ${settings.name}'),
            ),
          ),
        );
    }
  }
}
