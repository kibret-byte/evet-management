import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../providers/report_provider.dart';
import '../../widgets/common/app_drawer.dart';


class EnhancedReportsScreen extends StatefulWidget {
  const EnhancedReportsScreen({super.key});

  @override
  State<EnhancedReportsScreen> createState() => _EnhancedReportsScreenState();
}

class _EnhancedReportsScreenState extends State<EnhancedReportsScreen> {
  late ReportProvider _reportProvider;

  @override
  void initState() {
    super.initState();
    _reportProvider = Provider.of<ReportProvider>(context, listen: false);
    _reportProvider.initialize();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text('Dashboard'),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _reportProvider.refresh(),
          ),
        ],
      ),
      body: Consumer<ReportProvider>(
        builder: (context, provider, child) {
          if (provider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text('Error: ${provider.error}'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      provider.clearError();
                      provider.refresh();
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          return _buildDashboard(provider);
        },
      ),
    );
  }

  Widget _buildDashboard(ReportProvider provider) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary Cards
          Row(
            children: [
              Expanded(
                child: StreamBuilder<int>(
                  stream: provider.totalUsersStream,
                  builder: (context, snapshot) {
                    final value = snapshot.data ?? 0;
                    return buildProSummaryCard(
                      title: 'Total Users',
                      value: value,
                      icon: Icons.people,
                      color: Colors.blue,
                    );
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: StreamBuilder<int>(
                  stream: provider.activeEventsStream,
                  builder: (context, snapshot) {
                    final value = snapshot.data ?? 0;
                    return buildProSummaryCard(
                      title: 'Active Events',
                      value: value,
                      icon: Icons.event,
                      color: Colors.green,
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: StreamBuilder<int>(
                  stream: provider.newServiceProvidersStream,
                  builder: (context, snapshot) {
                    final value = snapshot.data ?? 0;
                    return buildProSummaryCard(
                      title: 'Service Providers',
                      value: value,
                      icon: Icons.handshake,
                      color: Colors.purple,
                    );
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: StreamBuilder<int>(
                  stream: provider.newClientsStream,
                  builder: (context, snapshot) {
                    final value = snapshot.data ?? 0;
                    return buildProSummaryCard(
                      title: 'Clients',
                      value: value,
                      icon: Icons.person,
                      color: Colors.orange,
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Verification Status Summary
          _buildVerificationStatusCard(provider),
          const SizedBox(height: 24),

          // Event Categories Chart
          StreamBuilder<Map<String, int>>(
            stream: provider.eventCategoriesStream,
            builder: (context, snapshot) {
              final data = snapshot.data ?? {};
              return _buildChartCard(
                'Event Categories',
                SizedBox(
                  height: 250,
                  child: PieChart(
                    PieChartData(
                      sections: _buildPieChartSections(data),
                      sectionsSpace: 0,
                      centerSpaceRadius: 20,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),

          // Legend for Pie Chart
          StreamBuilder<Map<String, int>>(
            stream: provider.eventCategoriesStream,
            builder: (context, snapshot) {
              final data = snapshot.data ?? {};
              return _buildEventCategoriesLegend(data);
            },
          ),

          // User Retention/Churn Chart
          StreamBuilder<Map<String, double>>(
            stream: provider.userRetentionStream,
            builder: (context, snapshot) {
              final data = snapshot.data ?? {'Day 1': 0, 'Day 7': 0, 'Day 30': 0};
              final keys = ['Day 1', 'Day 7', 'Day 30'];
              return _buildChartCard(
                'User Retention',
                SizedBox(
                  height: 220,
                  child: BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: 100,
                      barTouchData: BarTouchData(enabled: true),
                      titlesData: FlTitlesData(
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            getTitlesWidget: (value, meta) => Text('${value.toInt()}%'),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              if (value.toInt() >= 0 && value.toInt() < keys.length) {
                                return Text(keys[value.toInt()]);
                              }
                              return const Text('');
                            },
                          ),
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      barGroups: List.generate(keys.length, (i) {
                        return BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: data[keys[i]] ?? 0,
                              color: Colors.blue,
                              width: 24,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildVerificationStatusCard(ReportProvider provider) {
    final counts = provider.verificationCounts;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Verification Requests',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatusItem(
                  'Pending',
                  counts['pending'] ?? 0,
                  Colors.orange,
                  Icons.hourglass_empty,
                ),
                _buildStatusItem(
                  'Approved',
                  counts['approved'] ?? 0,
                  Colors.green,
                  Icons.check_circle,
                ),
                _buildStatusItem(
                  'Rejected',
                  counts['rejected'] ?? 0,
                  Colors.red,
                  Icons.cancel,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusItem(String label, int count, Color color, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(height: 8),
        Text(
          count.toString(),
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget buildProSummaryCard({
    required String title,
    required int value,
    required IconData icon,
    required Color color,
    String? subtitle,
  }) {
    final theme = Theme.of(context);
    return AnimatedContainer(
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
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: color.withOpacity(0.15),
                child: Icon(icon, color: color, size: 22),
              ),
              const Spacer(),
              if (subtitle != null)
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(color: color),
                ),
            ],
          ),
          const SizedBox(height: 18),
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
    );
  }

  Widget _buildChartCard(String title, Widget chart) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Divider(),
            chart,
          ],
        ),
      ),
    );
  }

  List<PieChartSectionData> _buildPieChartSections(Map<String, int> data) {
    final colors = [Colors.blue, Colors.green, Colors.orange, Colors.purple, Colors.red];
    final total = data.values.fold(0, (sum, value) => sum + value);

    return data.entries.map((entry) {
      final index = data.keys.toList().indexOf(entry.key);
      final percentage = total > 0 ? (entry.value / total * 100) : 0;

      return PieChartSectionData(
        value: entry.value.toDouble(),
        title: '${percentage.toStringAsFixed(0)}%',
        color: colors[index % colors.length],
        radius: 80,
        titleStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      );
    }).toList();
  }

  Widget _buildEventCategoriesLegend(Map<String, int> data) {
    final colors = [Colors.blue, Colors.green, Colors.orange, Colors.purple, Colors.red];

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 16,
      children: data.entries.map((entry) {
        final index = data.keys.toList().indexOf(entry.key);
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 16,
              height: 16,
              color: colors[index % colors.length],
            ),
            const SizedBox(width: 4),
            Text(entry.key),
          ],
        );
      }).toList(),
    );
  }
}
