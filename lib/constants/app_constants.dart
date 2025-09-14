class AppConstants {
  // Collection paths
  static const String usersCollection = 'users';
  static const String eventsCollection = 'events';
  static const String eventApplicationsCollection = 'event_applications';
  static const String chatsCollection = 'chats';
  static const String messagesCollection = 'messages';
  static const String participantsCollection = 'participants';
  static const String followersCollection = 'followers';
  static const String likesCollection = 'likes';
  static const String commentsCollection = 'comments';
  static const String artistProfilesCollection = 'artist_profiles';

  static const String subscriptionsCollection = 'subscriptions';

  // Event Categories
  static const List<String> eventCategories = [
    'Private Celebrations',
    'Corporate & Business Events',
    'Music Shows & Performances',
    'Entertainment Events',
    'Cultural & Social Gatherings',
    'Club & Party Nights',
    'Workshops & Masterclasses',
    'Faith-Based Events',
    'Educational & Awareness Events',
    'Fashion & Lifestyle',
    'Concert',
  ];

  // UI constants
  static const double defaultPadding = 16.0;
  static const double smallPadding = 8.0;
  static const double largePadding = 24.0;
  static const double borderRadius = 8.0;
  static const double cardElevation = 2.0;

  // Feature flags
  static const bool enablePushNotifications = true;
  static const bool enableOfflineSupport = true;
  static const bool enableAnalytics = true;

  // Subscription features
  static const List<String> freeFeatures = [
    'View events',
    'Create profile',
    'Apply to events',
  ];

  static const List<String> basicFeatures = [
    'View events',
    'Create profile',
    'Apply to events',
    'Chat with users',
    'Create events',
    'Advanced search',
  ];

  static const List<String> premiumFeatures = [
    'View events',
    'Create profile',
    'Apply to events',
    'Chat with users',
    'Create events',
    'Advanced search',
    'Create group chats',
    'Featured profile',
    'Priority applications',
  ];


  static const String groupList = '/group-list';
  static const String broadcastList = '/broadcast-list';
  static const String groupDetail = '/group-detail';
  static const String broadcastDetail = '/broadcast-detail';
}
