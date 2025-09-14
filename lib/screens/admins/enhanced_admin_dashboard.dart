import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../config/app_routes.dart';
import '../../services/enhanced_admin_service.dart';
import '../../widgets/common/app_drawer.dart';
import '../../utils/performance_monitor.dart';
import '../../widgets/admin/performance_monitor_widget.dart';

class EnhancedAdminDashboard extends StatefulWidget {
  const EnhancedAdminDashboard({super.key});

  @override
  State<EnhancedAdminDashboard> createState() => _EnhancedAdminDashboardState();
}

class _EnhancedAdminDashboardState extends State<EnhancedAdminDashboard> {
  final EnhancedAdminService _adminService = EnhancedAdminService();
  late Stream<Map<String, dynamic>> _dashboardStatsStream;
  late Stream<List<Map<String, dynamic>>> _recentActivityStream;
  int _selectedIndex = 0;
  
  // Performance monitoring
  final PerformanceMonitor _performanceMonitor = PerformanceMonitor();
  
  // Caching for recent activity
  List<Map<String, dynamic>>? _cachedRecentActivity;
  DateTime? _lastActivityFetch;
  static const Duration _activityCacheDuration = Duration(minutes: 2);

  @override
  void initState() {
    super.initState();
    _performanceMonitor.startOperation('dashboard_init');
    _dashboardStatsStream = _adminService.getDashboardStatsStream();
    _recentActivityStream = _adminService.getRecentActivityStream();
    _performanceMonitor.endOperation('dashboard_init');
  }

  void _onNavItemTapped(int index) {
    setState(() => _selectedIndex = index);
    switch (index) {
      case 0:
        // Home tab, no navigation needed
        break;
      case 1:
        Navigator.pushNamed(context, AppRoutes.userManagement);
        break;
      case 2:
        Navigator.pushNamed(context, AppRoutes.eventManagement);
        break;
      case 3:
        Navigator.pushNamed(context, AppRoutes.reports);
        break;
      case 4:
        Navigator.pushNamed(context, AppRoutes.performanceDashboard);
        break;
      case 5:
        Navigator.pushNamed(context, AppRoutes.contentModeration);
        break;
    }
  }

  // Optimized recent activity stream with caching
  Stream<List<Map<String, dynamic>>> get _optimizedRecentActivityStream {
    return _recentActivityStream.map((activities) {
      _performanceMonitor.startOperation('activity_processing');
      
      // Apply caching logic
      final now = DateTime.now();
      if (_cachedRecentActivity != null && 
          _lastActivityFetch != null &&
          now.difference(_lastActivityFetch!) < _activityCacheDuration) {
        _performanceMonitor.endOperation('activity_processing');
        return _cachedRecentActivity!;
      }
      
      // Process and cache new data
      final processedActivities = activities.take(10).toList(); // Limit to 10 items
      _cachedRecentActivity = processedActivities;
      _lastActivityFetch = now;
      
      _performanceMonitor.endOperation('activity_processing');
      return processedActivities;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        leading: Builder(
          builder:
              (context) => IconButton(
                icon: const Icon(Icons.menu),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
        ),
      ),
      drawer: const AppDrawer(),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {
            _dashboardStatsStream = _adminService.getDashboardStatsStream();
            _recentActivityStream = _adminService.getRecentActivityStream();
          });
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 80.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Real-time Stats Cards
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    SizedBox(
                      width: (MediaQuery.of(context).size.width - 48) / 2,
                      child: StreamBuilder<int>(
                        stream: _adminService.getTotalUsersStream(),
                        builder: (context, snapshot) {
                          final value = snapshot.data ?? 0;
                          return buildProStatCard(
                            title: 'Total Users',
                            value: value,
                            icon: Icons.people,
                            color: Colors.blue,
                            subtitle: 'Real-time',
                            onTap: () => Navigator.pushNamed(
                              context,
                              AppRoutes.userManagement,
                            ),
                          );
                        },
                      ),
                    ),
                    SizedBox(
                      width: (MediaQuery.of(context).size.width - 48) / 2,
                      child: StreamBuilder<int>(
                        stream: _adminService.getActiveEventsStream(),
                        builder: (context, snapshot) {
                          final value = snapshot.data ?? 0;
                          return buildProStatCard(
                            title: 'Active Events',
                            value: value,
                            icon: Icons.event,
                            color: Colors.green,
                            subtitle: 'Real-time',
                            onTap: () => Navigator.pushNamed(
                              context,
                              AppRoutes.eventManagement,
                            ),
                          );
                        },
                      ),
                    ),
                    SizedBox(
                      width: (MediaQuery.of(context).size.width - 48) / 2,
                      child: StreamBuilder<int>(
                        stream: _adminService.getPendingVerificationsStream(),
                        builder: (context, snapshot) {
                          final value = snapshot.data ?? 0;
                          return buildProStatCard(
                            title: 'Pending Verifications',
                            value: value,
                            icon: Icons.verified_user,
                            color: Colors.orange,
                            onTap: () => Navigator.pushNamed(
                              context,
                              AppRoutes.verificationRequests,
                            ),
                          );
                        },
                      ),
                    ),
                    SizedBox(
                      width: (MediaQuery.of(context).size.width - 48) / 2,
                      child: StreamBuilder<int>(
                        stream: _adminService.getActiveMonthlySubscribersStream(),
                        builder: (context, snapshot) {
                          final value = snapshot.data ?? 0;
                          return buildProStatCard(
                            title: 'Active Monthly Subscribers',
                            value: value,
                            icon: Icons.subscriptions,
                            color: Theme.of(context).colorScheme.primary,
                            subtitle: 'Real-time',
                            onTap: () {},
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Performance Monitor Widget (Debug Mode Only)
              const AdminPerformanceMonitorWidget(),
              // Recent Activity
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Recent Activity',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          TextButton(
                            onPressed:
                                () => Navigator.pushNamed(
                                  context,
                                  AppRoutes.activityLog,
                                ),
                            child: const Text('View All'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      StreamBuilder<List<Map<String, dynamic>>>(
                        stream: _optimizedRecentActivityStream,
                        builder: (context, snapshot) {
                          _performanceMonitor.startOperation('activity_builder');
                          
                          Widget result;
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            result = const Padding(
                              padding: EdgeInsets.symmetric(vertical: 32.0),
                              child: Center(
                                child: SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                            );
                          } else if (snapshot.hasError) {
                            result = const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16.0),
                              child: Text(
                                'Failed to load activity. Please try again.',
                                style: TextStyle(color: Colors.red),
                              ),
                            );
                          } else {
                            final activities = snapshot.data ?? [];
                            if (activities.isEmpty) {
                              result = const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16.0),
                                child: Center(child: Text('No recent activity')),
                              );
                            } else {
                              result = PerformanceWidget(
                                widgetName: 'recent_activity_list',
                                child: ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: activities.length.clamp(0, 5),
                                  separatorBuilder: (context, index) => const Divider(),
                                  itemBuilder: (context, index) {
                                    return _buildActivityItem(activities[index]);
                                  },
                                ),
                              );
                            }
                          }
                          
                          _performanceMonitor.endOperation('activity_builder');
                          return result;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              // Active Events Trend Chart
              StreamBuilder<List<int>>(
                stream: _adminService.getActiveEventsLast6MonthsStream(),
                builder: (context, snapshot) {
                  final data = snapshot.data ?? [0, 0, 0, 0, 0, 0];
                  return Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 2,
                    margin: const EdgeInsets.only(top: 24),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Active Events (Last 6 Months)',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          SizedBox(
                            height: 180,
                            child: LineChart(
                              LineChartData(
                                gridData: FlGridData(show: false),
                                titlesData: FlTitlesData(
                                  leftTitles: AxisTitles(
                                    sideTitles: SideTitles(showTitles: false),
                                  ),
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      getTitlesWidget: (value, meta) {
                                        final months = List.generate(6, (i) {
                                          final date = DateTime.now().subtract(Duration(days: (5 - i) * 30));
                                          return '${date.month}/${date.year.toString().substring(2)}';
                                        });
                                        if (value.toInt() >= 0 && value.toInt() < months.length) {
                                          return Text(months[value.toInt()]);
                                        }
                                        return const Text('');
                                      },
                                    ),
                                  ),
                                ),
                                borderData: FlBorderData(show: false),
                                lineBarsData: [
                                  LineChartBarData(
                                    spots: List.generate(
                                      data.length,
                                      (i) => FlSpot(i.toDouble(), data[i].toDouble()),
                                    ),
                                    isCurved: true,
                                    color: Colors.green,
                                    barWidth: 3,
                                    isStrokeCapRound: true,
                                    dotData: FlDotData(show: true),
                                    belowBarData: BarAreaData(
                                      show: true,
                                      color: Colors.green.withOpacity(0.2),
                                    ),
                                    showingIndicators: List.generate(data.length, (i) => i),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              // Revenue Trend Chart
              StreamBuilder<List<double>>(
                stream: _adminService.getRevenueLast6MonthsStream(),
                builder: (context, snapshot) {
                  final data = snapshot.data ?? [0, 0, 0, 0, 0, 0];
                  return Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 2,
                    margin: const EdgeInsets.only(top: 16, bottom: 24),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Revenue (Last 6 Months)',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          SizedBox(
                            height: 180,
                            child: LineChart(
                              LineChartData(
                                gridData: FlGridData(show: false),
                                titlesData: FlTitlesData(
                                  leftTitles: AxisTitles(
                                    sideTitles: SideTitles(showTitles: false),
                                  ),
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      getTitlesWidget: (value, meta) {
                                        final months = List.generate(6, (i) {
                                          final date = DateTime.now().subtract(Duration(days: (5 - i) * 30));
                                          return '${date.month}/${date.year.toString().substring(2)}';
                                        });
                                        if (value.toInt() >= 0 && value.toInt() < months.length) {
                                          return Text(months[value.toInt()]);
                                        }
                                        return const Text('');
                                      },
                                    ),
                                  ),
                                ),
                                borderData: FlBorderData(show: false),
                                lineBarsData: [
                                  LineChartBarData(
                                    spots: List.generate(
                                      data.length,
                                      (i) => FlSpot(i.toDouble(), data[i]),
                                    ),
                                    isCurved: true,
                                    color: Colors.purple,
                                    barWidth: 3,
                                    isStrokeCapRound: true,
                                    dotData: FlDotData(show: true),
                                    belowBarData: BarAreaData(
                                      show: true,
                                      color: Colors.purple.withOpacity(0.2),
                                    ),
                                    showingIndicators: List.generate(data.length, (i) => i),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onNavItemTapped,
        selectedItemColor: Theme.of(context).primaryColor,
        unselectedItemColor: Colors.grey[600],
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.people_alt), label: 'Users'),
          BottomNavigationBarItem(
            icon: Icon(Icons.event_available),
            label: 'Events',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.report),
            label: 'Report',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.speed),
            label: 'Performance',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shield),
            label: 'Safety',
          ),
        ],
      ),
    );
  }

  Widget buildProStatCard({
    required String title,
    required int value,
    required IconData icon,
    required Color color,
    String? subtitle,
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border(
            left: BorderSide(
              color: color,
              width: 5,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.08),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: color.withOpacity(0.15),
                  child: Icon(icon, color: color, size: 20),
                ),
                const Spacer(),
                if (subtitle != null)
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(color: color),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: value),
              duration: const Duration(milliseconds: 800),
              builder: (context, val, child) => Text(
                '$val',
                style: theme.textTheme.displaySmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityItem(Map<String, dynamic> activity) {
    _performanceMonitor.startOperation('build_activity_item');
    
    final action = activity['action'] ?? 'unknown_action';
    final timestamp = activity['timestamp'] as Timestamp?;
    final userId = activity['userId'] ?? 'unknown_user';

    final result = PerformanceWidget(
      widgetName: 'activity_item_$action',
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 8.0),
        leading: CircleAvatar(
          radius: 18,
          backgroundColor: _getActivityColor(action).withOpacity(0.2),
          child: Icon(
            _getActivityIcon(action),
            color: _getActivityColor(action),
            size: 18,
          ),
        ),
        title: Text(
          _formatActivityTitle(action),
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          'User ID: ${userId.substring(0, 8)}...',
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
        trailing: timestamp != null
            ? Text(
              _formatTime(timestamp.toDate()),
              style: TextStyle(fontSize: 10, color: Colors.grey[600]),
            )
            : null,
      ),
    );
    
    _performanceMonitor.endOperation('build_activity_item');
    return result;
  }

  Color _getActivityColor(String action) {
    switch (action.toLowerCase()) {
      case 'user_created':
        return Colors.green;
      case 'user_deleted':
        return Colors.red;
      case 'event_created':
        return Colors.blue;
      case 'verification_approved':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  IconData _getActivityIcon(String action) {
    switch (action.toLowerCase()) {
      case 'user_created':
        return Icons.person_add;
      case 'user_deleted':
        return Icons.person_remove;
      case 'event_created':
        return Icons.event_available;
      case 'verification_approved':
        return Icons.verified_user;
      default:
        return Icons.info;
    }
  }

  String _formatActivityTitle(String action) {
    switch (action.toLowerCase()) {
      case 'user_created':
        return 'New user registered';
      case 'user_deleted':
        return 'User account deleted';
      case 'event_created':
        return 'New event created';
      case 'verification_approved':
        return 'Verification approved';
      default:
        return action.replaceAll('_', ' ').toTitleCase();
    }
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inHours < 1) return '${difference.inMinutes}m ago';
    if (difference.inDays < 1) return '${difference.inHours}h ago';
    return '${difference.inDays}d ago';
  }
  Future<String> _getUserDisplayName(String userId) async {
    final timestamp = DateTime.now().toIso8601String();
    debugPrint('[$timestamp] [_getUserDisplayName] Start fetching display name for userId: $userId');

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      if (doc.exists) {
        final data = doc.data();
        final name = data?['firstName'] ?? 'Anonymous';

        debugPrint('[$timestamp] [_getUserDisplayName] User document found: $data');
        debugPrint('[$timestamp] [_getUserDisplayName] Resolved display name: $name');

        return name;
      } else {
        debugPrint('[$timestamp] [_getUserDisplayName] No document found for userId: $userId');
        return 'Anonymous';
      }
    } catch (e, stack) {
      debugPrint('[$timestamp] [_getUserDisplayName] ERROR while fetching userId: $userId');
      debugPrint('[$timestamp] [_getUserDisplayName] Exception: $e');
      debugPrint('[$timestamp] [_getUserDisplayName] StackTrace: $stack');

      return 'Anonymous';
    }
  }

}

extension StringExtension on String {
  String toTitleCase() {
    return split(' ')
        .map(
          (word) =>
              word.isNotEmpty
                  ? '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}'
                  : '',
        )
        .join(' ');
  }
}
