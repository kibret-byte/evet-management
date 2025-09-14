import 'package:final_event/config/theme.dart';
import 'package:final_event/features/auth/services/firebase_service.dart' show FirebaseService;
import 'package:final_event/providers/SimpleSubscriptionProvider.dart';

import 'package:final_event/providers/calendar_provider.dart';
import 'package:final_event/providers/enhanced_event_provider.dart';
import 'package:final_event/providers/organizer_provider.dart';
import 'package:final_event/providers/profile_stats_provider.dart';
import 'package:final_event/providers/report_provider.dart';
import 'package:final_event/providers/verification_provider.dart';
import 'package:final_event/services/firebase/firebase_core_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_event/providers/profile_provider.dart';
import 'package:final_event/providers/chat_provider.dart';
import 'package:final_event/config/app_routes.dart';
import 'package:final_event/screens/splash_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:final_event/services/push_notification_service.dart';

import 'providers/auth_provider.dart';
import 'providers/access_control_provider.dart';

void main() async {
  // Disable debug prints in release mode
  if (kReleaseMode) {
    debugPrint = (String? message, {int? wrapWidth}) {};
  }

  WidgetsFlutterBinding.ensureInitialized();
  
  // Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  try {
    // Initialize Firebase Service (this will also initialize Firebase Core)
    await FirebaseService().initialize();

    // Initialize Firebase Core Service
    await FirebaseCoreService().initialize();

    // Initialize Push Notification Service for content moderation alerts
    await PushNotificationService().initialize();

    // RevenueCat will be initialized when needed by the subscription provider
  } catch (e, stackTrace) {
    debugPrint('Error initializing Firebase: $e');
    debugPrint('Stack trace: $stackTrace');
  }
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Core providers - load immediately
        ChangeNotifierProvider(
          create: (_) => AuthProviderAuth(),
        ),
        ChangeNotifierProvider(create: (_) => AccessControlProvider()),
        
        // Lazy load non-critical providers for better performance
        ChangeNotifierProvider(create: (_) => EnhancedEventProvider()),
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
        ChangeNotifierProvider(create: (_) => CalendarProvider()),
        ChangeNotifierProvider(create: (_) => VerificationProvider()),
        ChangeNotifierProvider(create: (_) => ProfileStatsProvider()),
        ChangeNotifierProvider(create: (_) => OrganizerProvider()),
        ChangeNotifierProvider(create: (_) => ReportProvider()),
        ChangeNotifierProvider(create: (_) => SimpleSubscriptionProvider()),
      ],
      child: MaterialApp(
        title: 'Successino',
        theme: AppTheme.lightTheme,
        debugShowCheckedModeBanner: false,
        onGenerateRoute: AppRoutes.generateRoute,
        home: const SplashScreen(),
        // Performance optimizations
        builder: (context, child) {
          // Add performance overlay in debug mode
          if (kDebugMode) {
            return child!;
          }
          return child!;
        },
      ),
    );
  }
}
