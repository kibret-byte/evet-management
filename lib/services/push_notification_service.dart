import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase/firebase_core_service.dart';
import '../models/content_moderation.dart';

class PushNotificationService {
  final FirebaseCoreService _coreService;
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  
  // Singleton pattern
  static final PushNotificationService _instance = PushNotificationService._internal();
  factory PushNotificationService() => _instance;
  
  PushNotificationService._internal() : _coreService = FirebaseCoreService();

  // Notification channels for Android
  static const String _urgentChannelId = 'urgent_content_moderation';
  static const String _normalChannelId = 'normal_content_moderation';
  static const String _adminChannelId = 'admin_notifications';

  // Initialize the service
  Future<void> initialize() async {
    try {
      // Request permission for iOS
      await _requestPermission();
      
      // Initialize local notifications
      await _initializeLocalNotifications();
      
      // Set up Firebase messaging handlers
      await _setupFirebaseMessaging();
      
      // Subscribe admins to content moderation topics
      await _subscribeAdminsToTopics();
      
      debugPrint('✅ PushNotificationService initialized successfully');
    } catch (e) {
      debugPrint('❌ Error initializing PushNotificationService: $e');
    }
  }

  // Request notification permissions
  Future<void> _requestPermission() async {
    try {
      final settings = await _firebaseMessaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      debugPrint('User granted permission: ${settings.authorizationStatus}');
    } catch (e) {
      debugPrint('Error requesting permission: $e');
    }
  }

  // Initialize local notifications
  Future<void> _initializeLocalNotifications() async {
    try {
      // Initialize for Android
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      
      // Initialize for iOS
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _localNotifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      // Create notification channels for Android
      await _createNotificationChannels();
      
      debugPrint('✅ Local notifications initialized');
    } catch (e) {
      debugPrint('❌ Error initializing local notifications: $e');
    }
  }

  // Create notification channels for Android
  Future<void> _createNotificationChannels() async {
    try {
      // Urgent content moderation channel (high priority)
      const urgentChannel = AndroidNotificationChannel(
        _urgentChannelId,
        'Urgent Content Moderation',
        description: 'High-priority notifications for urgent content reports',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
        enableLights: true,
        ledColor: const Color(0xFFFF0000), // Red LED for urgency
      );

      // Normal content moderation channel
      const normalChannel = AndroidNotificationChannel(
        _normalChannelId,
        'Content Moderation',
        description: 'Regular notifications for content moderation',
        importance: Importance.defaultImportance,
        playSound: true,
        enableVibration: true,
      );

      // Admin notifications channel
      const adminChannel = AndroidNotificationChannel(
        _adminChannelId,
        'Admin Notifications',
        description: 'General admin notifications and updates',
        importance: Importance.defaultImportance,
        playSound: true,
        enableVibration: true,
      );

      await _localNotifications
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(urgentChannel);

      await _localNotifications
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(normalChannel);

      await _localNotifications
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(adminChannel);

      debugPrint('✅ Notification channels created');
    } catch (e) {
      debugPrint('❌ Error creating notification channels: $e');
    }
  }

  // Set up Firebase messaging handlers
  Future<void> _setupFirebaseMessaging() async {
    try {
      // Handle background messages
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

      // Handle foreground messages
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      // Handle when app is opened from notification
      FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationOpened);

      // Get initial message if app was opened from notification
      final initialMessage = await _firebaseMessaging.getInitialMessage();
      if (initialMessage != null) {
        _handleNotificationOpened(initialMessage);
      }

      debugPrint('✅ Firebase messaging handlers set up');
    } catch (e) {
      debugPrint('❌ Error setting up Firebase messaging: $e');
    }
  }

  // Subscribe admins to content moderation topics
  Future<void> _subscribeAdminsToTopics() async {
    try {
      // Subscribe to general content moderation topic
      await _firebaseMessaging.subscribeToTopic('content_moderation');
      
      // Subscribe to urgent reports topic
      await _firebaseMessaging.subscribeToTopic('urgent_reports');
      
      // Subscribe to admin notifications topic
      await _firebaseMessaging.subscribeToTopic('admin_notifications');
      
      debugPrint('✅ Subscribed to content moderation topics');
    } catch (e) {
      debugPrint('❌ Error subscribing to topics: $e');
    }
  }

  // Send urgent content moderation notification to admins
  Future<void> sendUrgentModerationAlert({
    required ContentReport report,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      // Get all admin users
      final adminUsers = await _getAdminUsers();
      
      for (final admin in adminUsers) {
        // Send push notification via Firebase
        await _sendPushNotification(
          userId: admin['id'],
          title: title,
          body: body,
          data: data ?? _createReportData(report),
          priority: NotificationPriority.high,
        );

        // Send local notification for immediate visibility
        await _showLocalNotification(
          id: _generateNotificationId(),
          title: title,
          body: body,
          payload: data?.toString() ?? _createReportData(report).toString(),
          channelId: _urgentChannelId,
          priority: Priority.high,
        );
      }

      debugPrint('✅ Urgent moderation alerts sent to ${adminUsers.length} admins');
    } catch (e) {
      debugPrint('❌ Error sending urgent moderation alerts: $e');
    }
  }

  // Send normal content moderation notification
  Future<void> sendNormalModerationNotification({
    required ContentReport report,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      // Get all admin users
      final adminUsers = await _getAdminUsers();
      
      for (final admin in adminUsers) {
        // Send push notification via Firebase
        await _sendPushNotification(
          userId: admin['id'],
          title: title,
          body: body,
          data: data ?? _createReportData(report),
          priority: NotificationPriority.normal,
        );

        // Send local notification
        await _showLocalNotification(
          id: _generateNotificationId(),
          title: title,
          body: body,
          payload: data?.toString() ?? _createReportData(report).toString(),
          channelId: _normalChannelId,
          priority: Priority.defaultPriority,
        );
      }

      debugPrint('✅ Normal moderation notifications sent to ${adminUsers.length} admins');
    } catch (e) {
      debugPrint('❌ Error sending normal moderation notifications: $e');
    }
  }

  // Send 24-hour compliance reminder
  Future<void> sendComplianceReminder({
    required List<ContentReport> overdueReports,
    required String title,
    required String body,
  }) async {
    try {
      // Get all admin users
      final adminUsers = await _getAdminUsers();
      
      for (final admin in adminUsers) {
        // Send push notification via Firebase
        await _sendPushNotification(
          userId: admin['id'],
          title: title,
          body: body,
          data: {
            'type': 'compliance_reminder',
            'overdueCount': overdueReports.length,
            'timestamp': DateTime.now().toIso8601String(),
          },
          priority: NotificationPriority.high,
        );

        // Send local notification
        await _showLocalNotification(
          id: _generateNotificationId(),
          title: title,
          body: body,
          payload: 'compliance_reminder_${overdueReports.length}',
          channelId: _urgentChannelId,
          priority: Priority.high,
        );
      }

      debugPrint('✅ Compliance reminders sent to ${adminUsers.length} admins');
    } catch (e) {
      debugPrint('❌ Error sending compliance reminders: $e');
    }
  }

  // Get admin users from Firestore
  Future<List<Map<String, dynamic>>> _getAdminUsers() async {
    try {
      final snapshot = await _coreService.firestore
          .collection('users')
          .where('role', isEqualTo: 'admin')
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      debugPrint('❌ Error getting admin users: $e');
      return [];
    }
  }

  // Send push notification via Firebase
  Future<void> _sendPushNotification({
    required String userId,
    required String title,
    required String body,
    required Map<String, dynamic> data,
    required NotificationPriority priority,
  }) async {
    try {
      // Store notification in Firestore for delivery tracking
      await _coreService.firestore.collection('push_notifications').add({
        'userId': userId,
        'title': title,
        'body': body,
        'data': data,
        'priority': priority.toString(),
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'scheduledFor': FieldValue.serverTimestamp(),
      });

      debugPrint('✅ Push notification queued for user: $userId');
    } catch (e) {
      debugPrint('❌ Error queuing push notification: $e');
    }
  }

  // Show local notification
  Future<void> _showLocalNotification({
    required int id,
    required String title,
    required String body,
    required String payload,
    required String channelId,
    required Priority priority,
  }) async {
    try {
      final androidDetails = AndroidNotificationDetails(
        _urgentChannelId,
        'Urgent Content Moderation',
        channelDescription: 'High-priority notifications for urgent content reports',
        importance: Importance.high,
        priority: Priority.high,
        showWhen: true,
        enableVibration: true,
        enableLights: true,
        ledColor: const Color(0xFFFF0000),
        playSound: true,
        sound: RawResourceAndroidNotificationSound('notification_sound'),
        largeIcon: DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
        styleInformation: BigTextStyleInformation(body),
      );

      final iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: 'notification_sound.aiff',
        badgeNumber: 1,
        attachments: [],
        categoryIdentifier: 'content_moderation',
        threadIdentifier: 'content_moderation_thread',
      );

      final details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _localNotifications.show(
        id,
        title,
        body,
        details,
        payload: payload,
      );

      debugPrint('✅ Local notification shown: $title');
    } catch (e) {
      debugPrint('❌ Error showing local notification: $e');
    }
  }

  // Create report data for notifications
  Map<String, dynamic> _createReportData(ContentReport report) {
    return {
      'type': 'content_report',
      'reportId': report.id,
      'contentType': report.contentType.toString(),
      'reason': report.reason.toString(),
      'contentId': report.reportedContentId,
      'reporterId': report.reporterId,
      'contentOwnerId': report.contentOwnerId,
      'reportedAt': report.reportedAt.toIso8601String(),
      'timestamp': DateTime.now().toIso8601String(),
    };
  }

  // Generate unique notification ID
  int _generateNotificationId() {
    return DateTime.now().millisecondsSinceEpoch.remainder(100000);
  }

  // Handle foreground messages
  void _handleForegroundMessage(RemoteMessage message) {
    debugPrint('📱 Foreground message received: ${message.messageId}');
    
    // Show local notification for foreground messages
    if (message.notification != null) {
      _showLocalNotification(
        id: _generateNotificationId(),
        title: message.notification!.title ?? 'New Notification',
        body: message.notification!.body ?? '',
        payload: message.data.toString(),
        channelId: _normalChannelId,
        priority: Priority.defaultPriority,
      );
    }
  }

  // Handle notification opened
  void _handleNotificationOpened(RemoteMessage message) {
    debugPrint('🔗 Notification opened: ${message.messageId}');
    
    // Handle navigation based on notification data
    if (message.data['type'] == 'content_report') {
      // Navigate to content moderation screen
      _navigateToContentModeration(message.data);
    } else if (message.data['type'] == 'compliance_reminder') {
      // Navigate to compliance dashboard
      _navigateToComplianceDashboard();
    }
  }

  // Navigate to content moderation screen
  void _navigateToContentModeration(Map<String, dynamic> data) {
    // This will be implemented in the UI layer
    debugPrint('🧭 Navigating to content moderation with data: $data');
  }

  // Navigate to compliance dashboard
  void _navigateToComplianceDashboard() {
    // This will be implemented in the UI layer
    debugPrint('🧭 Navigating to compliance dashboard');
  }

  // Handle notification tap
  void _onNotificationTapped(NotificationResponse response) {
    debugPrint('👆 Local notification tapped: ${response.payload}');
    
    // Parse payload and handle navigation
    if (response.payload != null) {
      try {
        // Handle different notification types
        if (response.payload!.contains('content_report')) {
          _navigateToContentModeration({});
        } else if (response.payload!.contains('compliance_reminder')) {
          _navigateToComplianceDashboard();
        }
      } catch (e) {
        debugPrint('❌ Error handling notification tap: $e');
      }
    }
  }

  // Get FCM token for current user
  Future<String?> getFCMToken() async {
    try {
      final token = await _firebaseMessaging.getToken();
      debugPrint('🔑 FCM Token: $token');
      return token;
    } catch (e) {
      debugPrint('❌ Error getting FCM token: $e');
      return null;
    }
  }

  // Update user's FCM token in Firestore
  Future<void> updateUserFCMToken(String userId, String? token) async {
    try {
      if (token != null) {
        await _coreService.firestore.collection('users').doc(userId).update({
          'fcmToken': token,
          'lastTokenUpdate': FieldValue.serverTimestamp(),
        });
        debugPrint('✅ FCM token updated for user: $userId');
      }
    } catch (e) {
      debugPrint('❌ Error updating FCM token: $e');
    }
  }

  // Dispose of service resources
  void dispose() {
    debugPrint('🔄 Disposing PushNotificationService resources');
    
    // Unsubscribe from topics
    _firebaseMessaging.unsubscribeFromTopic('content_moderation');
    _firebaseMessaging.unsubscribeFromTopic('urgent_reports');
    _firebaseMessaging.unsubscribeFromTopic('admin_notifications');
    
    debugPrint('✅ PushNotificationService resources disposed successfully');
  }
}

// Background message handler (must be top-level function)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('🌙 Background message received: ${message.messageId}');
  
  // Handle background messages here
  // You can perform background tasks like updating local storage
}

// Notification priority enum
enum NotificationPriority {
  low,
  normal,
  high,
  urgent,
}
