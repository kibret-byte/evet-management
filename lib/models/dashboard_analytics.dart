class DashboardAnalytics {
  final int totalUsers;
  final int newUsersThisMonth;
  final String userGrowthPercentage;
  final int activeEvents;
  final int newArtists;
  final String artistGrowthPercentage;
  final int newOrganizers;
  final String organizerGrowthPercentage;
  final List<UserGrowthData> userGrowthData;
  final Map<String, int> eventCategoriesData;
  final List<ActivityItem> recentActivities;

  DashboardAnalytics({
    required this.totalUsers,
    required this.newUsersThisMonth,
    required this.userGrowthPercentage,
    required this.activeEvents,
    required this.newArtists,
    required this.artistGrowthPercentage,
    required this.newOrganizers,
    required this.organizerGrowthPercentage,
    required this.userGrowthData,
    required this.eventCategoriesData,
    required this.recentActivities,
  });
}

class UserGrowthData {
  final DateTime date;
  final int userCount;

  UserGrowthData({
    required this.date,
    required this.userCount,
  });
}

class ActivityItem {
  final String title;
  final String description;
  final String timeAgo;
  final String iconName;
  final String color;

  ActivityItem({
    required this.title,
    required this.description,
    required this.timeAgo,
    required this.iconName,
    required this.color,
  });
}
// TODO Implement this library.
