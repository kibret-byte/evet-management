import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_event/models/content_moderation.dart';
import 'package:final_event/services/content_moderation_service.dart';
import 'package:final_event/providers/auth_provider.dart';
import 'package:final_event/utils/performance_monitor.dart';
import 'package:final_event/utils/memory_optimizer.dart';
import 'package:final_event/utils/safe_context.dart';
import 'package:final_event/widgets/common/app_drawer.dart';
import 'content_detail_view_screen.dart';
import 'dart:async';

class ContentModerationScreen extends StatefulWidget {
  const ContentModerationScreen({super.key});

  @override
  State<ContentModerationScreen> createState() => _ContentModerationScreenState();
}

class _ContentModerationScreenState extends State<ContentModerationScreen>
    with SingleTickerProviderStateMixin, MemoryOptimizedWidget<ContentModerationScreen> {
  late TabController _tabController;
  final ContentModerationService _moderationService = ContentModerationService();
  Map<String, dynamic> _stats = {};
  bool _isLoadingStats = true;
  
  // Performance optimizations
  StreamSubscription<Map<String, dynamic>>? _complianceStreamSubscription;
  Map<String, dynamic> _cachedComplianceStats = {};
  bool _isComplianceLoading = true;
  Timer? _refreshTimer;
  
  // User data caching for performance
  final Map<String, String> _userNameCache = {};
  final Map<String, Map<String, dynamic>?> _contentCache = {};

  @override
  void initState() {
    super.initState();
    PerformanceMonitor().startOperation('content_moderation_screen_init');
    _tabController = TabController(length: 4, vsync: this);
    _loadStats();
    _loadInitialComplianceData();
    _initializeComplianceStream();
    PerformanceMonitor().endOperation('content_moderation_screen_init');
  }

  // Load initial compliance data immediately
  Future<void> _loadInitialComplianceData() async {
    try {
      final stats = await _moderationService.getModerationStatsWithCompliance();
      if (mounted) {
        setState(() {
          _cachedComplianceStats = stats;
          _isComplianceLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Failed to load initial compliance data: $e');
      if (mounted) {
        setState(() {
          _isComplianceLoading = false;
          // Set default values if loading fails
          _cachedComplianceStats = {
            'pendingReports': 0,
            'totalReports': 0,
            'totalBlocks': 0,
            'overdueReports': 0,
            'complianceRate': 100,
            'isCompliant': true,
          };
        });
      }
    }
  }

  // Optimized compliance stream initialization
  void _initializeComplianceStream() {
    _complianceStreamSubscription = Stream.periodic(
      const Duration(minutes: 5),
      (_) async {
        try {
          return await _moderationService.getModerationStatsWithCompliance();
        } catch (e) {
          return {
            'pendingReports': 0,
            'totalReports': 0,
            'totalBlocks': 0,
            'overdueReports': 0,
            'complianceRate': 100,
            'isCompliant': true,
          };
        }
      },
    ).asyncMap((future) => future).listen(
      (stats) {
        if (mounted) {
          setState(() {
            _cachedComplianceStats = stats;
            _isComplianceLoading = false;
          });
        }
      },
      onError: (error) {
        debugPrint('Compliance stream error: $error');
        if (mounted) {
          setState(() {
            _isComplianceLoading = false;
          });
        }
      },
    );
  }

  @override
  void dispose() {
    // Properly dispose streams and timers
    _complianceStreamSubscription?.cancel();
    _refreshTimer?.cancel();
    _tabController.dispose();
    
    // Clear caches
    _userNameCache.clear();
    _contentCache.clear();
    
    super.dispose();
  }

  // Optimized refresh method with mounted check
  void _refreshData() {
    if (!mounted) return;
    
    setState(() {
      _isLoadingStats = true;
    });
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final stats = await _moderationService.getModerationStats();
      if (mounted) {
        setState(() {
          _stats = stats;
          _isLoadingStats = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingStats = false;
        });
        SafeContext.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load statistics: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.shield,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Content Moderation',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: Colors.white,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Safety & Compliance',
                    style: const TextStyle(
                      fontWeight: FontWeight.w400,
                      fontSize: 11,
                      color: Colors.white70,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu, color: Colors.white, size: 20),
            onPressed: () => Scaffold.of(context).openDrawer(),
            padding: const EdgeInsets.all(8),
            constraints: const BoxConstraints(
              minWidth: 36,
              minHeight: 36,
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white, size: 20),
            onPressed: _refreshData,
            tooltip: 'Refresh Reports',
            padding: const EdgeInsets.all(8),
            constraints: const BoxConstraints(
              minWidth: 36,
              minHeight: 36,
            ),
          ),
          const SizedBox(width: 4),
          // Optimized compliance indicator
          _buildComplianceIndicator(),
        ],
        elevation: 0,
        backgroundColor: Colors.transparent,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Theme.of(context).primaryColor,
                Theme.of(context).primaryColor.withOpacity(0.8),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 11,
          ),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w400,
            fontSize: 10,
          ),
          dividerColor: Colors.transparent,
          tabs: const [
            Tab(
              icon: Icon(Icons.pending_actions, size: 16),
              text: 'Pending',
            ),
            Tab(
              icon: Icon(Icons.verified, size: 16),
              text: 'Reviewed',
            ),
            Tab(
              icon: Icon(Icons.analytics, size: 16),
              text: 'Stats',
            ),
            Tab(
              icon: Icon(Icons.settings, size: 16),
              text: 'Settings',
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Optimized compliance banner
          _buildComplianceBanner(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildLazyTab(0, () => _buildPendingReportsTab()),
                _buildLazyTab(1, () => _buildReviewedReportsTab()),
                _buildLazyTab(2, () => _buildStatisticsTab()),
                _buildLazyTab(3, () => _buildSettingsTab()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Optimized compliance indicator widget with const where possible
  Widget _buildComplianceIndicator() {
    if (_isComplianceLoading) {
      return const SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
        ),
      );
    }

    final isCompliant = _cachedComplianceStats['isCompliant'] ?? true;
    final complianceRate = _cachedComplianceStats['complianceRate'] ?? 100;
    final overdueReports = _cachedComplianceStats['overdueReports'] ?? 0;
    
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isCompliant ? Icons.check_circle : Icons.warning,
          color: isCompliant ? Colors.green : Colors.orange,
          size: 16,
        ),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$complianceRate%',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              isCompliant ? 'Compliant' : 'Warning',
              style: const TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.w500,
                fontSize: 9,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        if (overdueReports > 0) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.8),
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: Colors.red.withOpacity(0.3),
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.timer,
                  color: Colors.white,
                  size: 10,
                ),
                const SizedBox(width: 3),
                Text(
                  '$overdueReports',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // Optimized compliance banner widget with const where possible
  Widget _buildComplianceBanner() {
    if (_isComplianceLoading) {
      return const SizedBox.shrink();
    }

    final isCompliant = _cachedComplianceStats['isCompliant'] ?? true;
    final overdueReports = _cachedComplianceStats['overdueReports'] ?? 0;
    
    if (isCompliant && overdueReports == 0) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isCompliant 
            ? [Colors.orange.shade100, Colors.orange.shade50]
            : [Colors.red.shade100, Colors.red.shade50],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCompliant ? Colors.orange.shade300 : Colors.red.shade300,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: (isCompliant ? Colors.orange : Colors.red).withOpacity(0.2),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isCompliant ? Colors.orange.shade600 : Colors.red.shade600,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isCompliant ? Icons.warning_amber_rounded : Icons.error_outline,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCompliant 
                      ? '⚠️ Warning: Reports Approaching 24-Hour Limit'
                      : '🚨 ALERT: Reports Exceeding 24-Hour Review Limit',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isCompliant ? Colors.orange.shade800 : Colors.red.shade800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                if (overdueReports > 0) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.red.shade600,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.timer,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$overdueReports report(s) require immediate attention',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  Text(
                    'Some reports are approaching the 24-hour review deadline',
                    style: TextStyle(
                      color: isCompliant ? Colors.orange.shade700 : Colors.red.shade700,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 16),
          ElevatedButton.icon(
            onPressed: () => _autoEscalateOverdueReports(),
            style: ElevatedButton.styleFrom(
              backgroundColor: isCompliant ? Colors.orange.shade600 : Colors.red.shade600,
              foregroundColor: Colors.white,
              elevation: 4,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: Icon(
              isCompliant ? Icons.arrow_upward : Icons.priority_high,
              size: 18,
            ),
            label: Text(
              isCompliant ? 'Review Now' : 'Escalate',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingReportsTab() {
    return StreamBuilder<List<ContentReport>>(
      stream: _moderationService.getContentReports(status: ModerationStatus.pending),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildErrorState(
            'Failed to load pending reports',
            snapshot.error.toString(),
            () => setState(() {}),
          );
        }

        if (!snapshot.hasData) {
          return _buildLoadingState('Loading pending reports...');
        }

        final reports = snapshot.data!;

        if (reports.isEmpty) {
          return _buildEmptyState(
            Icons.check_circle_outline,
            'No Pending Reports',
            'All content reports have been reviewed',
            Colors.green,
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            setState(() {});
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: reports.length,
            // Optimize list performance
            addAutomaticKeepAlives: false,
            addRepaintBoundaries: false,
            itemBuilder: (context, index) {
              final report = reports[index];
              return _buildReportCard(report, true);
            },
          ),
        );
      },
    );
  }

  Widget _buildReviewedReportsTab() {
    return StreamBuilder<List<ContentReport>>(
      stream: _moderationService.getContentReports(status: ModerationStatus.reviewed),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildErrorState(
            'Failed to load reviewed reports',
            snapshot.error.toString(),
            () => setState(() {}),
          );
        }

        if (!snapshot.hasData) {
          return _buildLoadingState('Loading reviewed reports...');
        }

        final reports = snapshot.data!;

        if (reports.isEmpty) {
          return _buildEmptyState(
            Icons.history,
            'No Reviewed Reports',
            'No reports have been reviewed yet',
            Colors.grey,
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            setState(() {});
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: reports.length,
            // Optimize list performance
            addAutomaticKeepAlives: false,
            addRepaintBoundaries: false,
            itemBuilder: (context, index) {
              final report = reports[index];
              return _buildReportCard(report, false);
            },
          ),
        );
      },
    );
  }

  // Optimized loading state with better performance and const constructors
  Widget _buildLoadingState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  // Optimized error state with better performance and const constructors
  Widget _buildErrorState(String title, String error, VoidCallback onRetry) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red[300],
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              error,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Optimized empty state with better performance and const constructors
  Widget _buildEmptyState(IconData icon, String title, String subtitle, Color color) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 64,
              color: color,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // Lazy tab builder for better performance
  Widget _buildLazyTab(int index, Widget Function() builder) {
    return FutureBuilder<Widget>(
      future: Future.microtask(builder),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return snapshot.data!;
        }
        return const Center(
          child: CircularProgressIndicator(),
        );
      },
    );
  }

  // Performance-optimized report card builder
  Widget _buildReportCard(ContentReport report, bool isPending) {
    final theme = Theme.of(context);
    final timeAgo = _getTimeAgo(report.reportedAt);
    
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _getStatusBorderColor(report.status),
            width: 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getReasonColor(report.reason),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _getReasonDisplayName(report.reason),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: _getStatusColor(report.status).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _getStatusDisplayName(report.status),
                      style: TextStyle(
                        color: _getStatusColor(report.status),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    _getContentTypeIcon(report.contentType),
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _getContentTypeDisplayName(report.contentType),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    timeAgo,
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Optimized user display name with caching
              _buildUserDisplayName(report.reporterId, 'Reported by: '),
              const SizedBox(height: 12),
              
              // Reported Content Section
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.red.withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: Colors.red,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Reported Content:',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.red,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Optimized content display with lazy loading
                    _buildReportedContentSection(report, theme),
                  ],
                ),
              ),
              
              const SizedBox(height: 12),
              
              // Report Description
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.description,
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Report Description:',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.primary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      report.description,
                      style: TextStyle(
                        fontSize: 14,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              
              if (isPending) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _reviewReport(report, ModerationStatus.approved),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: const Icon(Icons.check, size: 16),
                        label: const Text('Approve'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _reviewReport(report, ModerationStatus.rejected),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: const Icon(Icons.close, size: 16),
                        label: const Text('Reject'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _showReviewDialog(report),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: const Icon(Icons.edit, size: 16),
                        label: const Text('Review'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // Optimized user display name widget with caching
  Widget _buildUserDisplayName(String userId, String prefix) {
    if (_userNameCache.containsKey(userId)) {
      return Text(
        '$prefix${_userNameCache[userId]}',
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
          fontSize: 13,
        ),
      );
    }

    return FutureBuilder<String>(
      future: _getUserDisplayName(userId),
      builder: (context, snapshot) {
        final userName = snapshot.data ?? 'Anonymous User';
        _userNameCache[userId] = userName;
        return Text(
          '$prefix$userName',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
            fontSize: 13,
          ),
        );
      },
    );
  }

  // Optimized reported content section with lazy loading
  Widget _buildReportedContentSection(ContentReport report, ThemeData theme) {
    if (_contentCache.containsKey(report.id)) {
      final content = _contentCache[report.id];
      if (content == null) {
        return Text(
          'Content not found or has been removed',
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 12,
            fontStyle: FontStyle.italic,
          ),
        );
      }
      
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Content Owner
          _buildUserDisplayName(report.contentOwnerId, 'Posted by: '),
          const SizedBox(height: 6),
          
          // Actual Content - Clickable
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  'Tap to view details',
                  style: TextStyle(
                    fontSize: 10,
                    color: theme.colorScheme.primary,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => _navigateToContentDetail(report, content),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: theme.colorScheme.outline.withOpacity(0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          content['text'] ?? content['message'] ?? content['description'] ?? 'No content available',
                          style: TextStyle(
                            fontSize: 13,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.open_in_new,
                        size: 16,
                        color: theme.colorScheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          
          // Additional content details
          if (content['title'] != null) ...[
            const SizedBox(height: 4),
            Text(
              'Title: ${content['title']}',
              style: TextStyle(
                fontSize: 11,
                color: theme.colorScheme.onSurface.withOpacity(0.7),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      );
    }

    return FutureBuilder<Map<String, dynamic>?>(
      future: _getReportedContent(report),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Row(
            children: [
              SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 8),
              Text('Loading content...', style: TextStyle(fontSize: 12)),
            ],
          );
        }
        
        final content = snapshot.data;
        if (content == null) {
          return Text(
            'Content not found or has been removed',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 12,
              fontStyle: FontStyle.italic,
            ),
          );
        }
        
        _contentCache[report.id] = content;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Content Owner
            _buildUserDisplayName(report.contentOwnerId, 'Posted by: '),
            const SizedBox(height: 6),
            
            // Actual Content - Clickable
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    'Tap to view details',
                    style: TextStyle(
                      fontSize: 10,
                      color: theme.colorScheme.primary,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => _navigateToContentDetail(report, content),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: theme.colorScheme.outline.withOpacity(0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            content['text'] ?? content['message'] ?? content['description'] ?? 'No content available',
                            style: TextStyle(
                              fontSize: 13,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.open_in_new,
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            
            // Additional content details
            if (content['title'] != null) ...[
              const SizedBox(height: 4),
              Text(
                'Title: ${content['title']}',
                style: TextStyle(
                  fontSize: 11,
                  color: theme.colorScheme.onSurface.withOpacity(0.7),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildStatisticsTab() {
    final theme = Theme.of(context);
    
    return RefreshIndicator(
      onRefresh: _loadStats,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Moderation Overview',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            
            if (_isLoadingStats)
              const Center(child: CircularProgressIndicator())
            else ...[
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      title: 'Pending Reports',
                      value: _stats['pendingReports'] ?? 0,
                      icon: Icons.pending,
                      color: Colors.orange,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildStatCard(
                      title: 'Total Reports',
                      value: _stats['totalReports'] ?? 0,
                      icon: Icons.report,
                      color: Colors.red,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildStatCard(
                title: 'Total Blocks',
                value: _stats['totalBlocks'] ?? 0,
                icon: Icons.block,
                color: Colors.grey,
              ),
              const SizedBox(height: 24),
              
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.verified,
                            color: Colors.blue,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '24-Hour Response Commitment',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildCommitmentItem(
                        '✓ All reports reviewed within 24 hours',
                        Icons.schedule,
                        Colors.green,
                      ),
                      const SizedBox(height: 8),
                      _buildCommitmentItem(
                        '✓ Offending content removed immediately',
                        Icons.delete,
                        Colors.red,
                      ),
                      const SizedBox(height: 8),
                      _buildCommitmentItem(
                        '✓ Users who provided offending content ejected',
                        Icons.person_off,
                        Colors.orange,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // Optimized stat card builder
  Widget _buildStatCard({
    required String title,
    required int value,
    required IconData icon,
    required Color color,
  }) {
    final theme = Theme.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border(
          left: BorderSide(
            color: color,
            width: 4,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, 4),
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
                child: Icon(icon, color: color, size: 18),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '$value',
            style: theme.textTheme.headlineSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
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

  Widget _buildCommitmentItem(String text, IconData icon, Color color) {
    return Row(
      children: [
        Icon(icon, color: color, size: 16),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsTab() {
    final theme = Theme.of(context);
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Content Filter Settings',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                _buildSettingTile(
                  'Auto Moderation',
                  'Automatically filter inappropriate content',
                  Icons.shield,
                  true,
                  (value) {
                    // TODO: Implement filter settings update
                  },
                ),
                const Divider(height: 1),
                _buildSettingTile(
                  'Profanity Filter',
                  'Filter profane language',
                  Icons.block,
                  true,
                  (value) {
                    // TODO: Implement filter settings update
                  },
                ),
                const Divider(height: 1),
                _buildSettingTile(
                  'Spam Detection',
                  'Detect and filter spam content',
                  Icons.block,
                  true,
                  (value) {
                    // TODO: Implement filter settings update
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingTile(
    String title,
    String subtitle,
    IconData icon,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.blue.withOpacity(0.1),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, color: Colors.blue, size: 18),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(subtitle),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeColor: Colors.blue,
      ),
    );
  }

  // Performance-optimized review report method
  Future<void> _reviewReport(ContentReport report, ModerationStatus status) async {
    try {
      final moderatorId = context.read<AuthProviderAuth>().user?.uid ?? '';
      
      await _moderationService.reviewContentReport(
        reportId: report.id,
        status: status,
        moderatorId: moderatorId,
        action: status == ModerationStatus.rejected 
            ? ModerationAction.remove_content 
            : null,
      );

      // Clear caches for this report
      _contentCache.remove(report.id);

      if (mounted) {
        SafeContext.of(context).showSnackBar(
          SnackBar(
            content: Text('Report ${status == ModerationStatus.approved ? 'approved' : 'rejected'}'),
            backgroundColor: status == ModerationStatus.approved ? Colors.green : Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        SafeContext.of(context).showSnackBar(
          SnackBar(
            content: Text('Error reviewing report: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showReviewDialog(ContentReport report) {
    if (!mounted) return;
    
    showDialog(
      context: context,
      builder: (context) => _ReviewReportDialog(report: report),
    );
  }

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  Color _getReasonColor(ReportReason reason) {
    switch (reason) {
      case ReportReason.spam:
        return Colors.grey;
      case ReportReason.inappropriate:
        return Colors.orange;
      case ReportReason.harassment:
        return Colors.red;
      case ReportReason.violence:
        return Colors.red.shade800;
      case ReportReason.hate_speech:
        return Colors.red.shade900;
      case ReportReason.fake_news:
        return Colors.purple;
      case ReportReason.copyright:
        return Colors.blue;
      case ReportReason.other:
        return Colors.grey;
    }
  }

  Color _getStatusColor(ModerationStatus status) {
    switch (status) {
      case ModerationStatus.pending:
        return Colors.orange;
      case ModerationStatus.reviewed:
        return Colors.blue;
      case ModerationStatus.approved:
        return Colors.green;
      case ModerationStatus.rejected:
        return Colors.red;
      case ModerationStatus.removed:
        return Colors.grey;
    }
  }

  Color _getStatusBorderColor(ModerationStatus status) {
    switch (status) {
      case ModerationStatus.pending:
        return Colors.orange.withOpacity(0.3);
      case ModerationStatus.reviewed:
        return Colors.blue.withOpacity(0.3);
      case ModerationStatus.approved:
        return Colors.green.withOpacity(0.3);
      case ModerationStatus.rejected:
        return Colors.red.withOpacity(0.3);
      case ModerationStatus.removed:
        return Colors.grey.withOpacity(0.3);
    }
  }

  String _getStatusDisplayName(ModerationStatus status) {
    switch (status) {
      case ModerationStatus.pending:
        return 'Pending';
      case ModerationStatus.reviewed:
        return 'Reviewed';
      case ModerationStatus.approved:
        return 'Approved';
      case ModerationStatus.rejected:
        return 'Rejected';
      case ModerationStatus.removed:
        return 'Removed';
    }
  }

  String _getReasonDisplayName(ReportReason reason) {
    switch (reason) {
      case ReportReason.spam:
        return 'Spam';
      case ReportReason.inappropriate:
        return 'Inappropriate';
      case ReportReason.harassment:
        return 'Harassment';
      case ReportReason.violence:
        return 'Violence';
      case ReportReason.hate_speech:
        return 'Hate Speech';
      case ReportReason.fake_news:
        return 'Fake News';
      case ReportReason.copyright:
        return 'Copyright';
      case ReportReason.other:
        return 'Other';
    }
  }

  String _getContentTypeDisplayName(ContentType type) {
    switch (type) {
      case ContentType.message:
        return 'Message';
      case ContentType.broadcast:
        return 'Broadcast';
      case ContentType.event:
        return 'Event';
      case ContentType.profile:
        return 'Profile';
      case ContentType.comment:
        return 'Comment';
    }
  }

  IconData _getContentTypeIcon(ContentType type) {
    switch (type) {
      case ContentType.message:
        return Icons.message;
      case ContentType.broadcast:
        return Icons.broadcast_on_personal;
      case ContentType.event:
        return Icons.event;
      case ContentType.profile:
        return Icons.person;
      case ContentType.comment:
        return Icons.comment;
    }
  }

  Future<String> _getUserDisplayName(String userId) async {
    if (_userNameCache.containsKey(userId)) {
      return _userNameCache[userId]!;
    }

    try {
      final userData = await _moderationService.getUserById(userId);
      final displayName = userData?['displayName'] ?? 'Anonymous User';
      _userNameCache[userId] = displayName;
      return displayName;
    } catch (e) {
      debugPrint('Error getting user display name: $e');
      _userNameCache[userId] = 'Anonymous User';
      return 'Anonymous User';
    }
  }

  Future<Map<String, dynamic>?> _getReportedContent(ContentReport report) async {
    if (_contentCache.containsKey(report.id)) {
      return _contentCache[report.id];
    }

    try {
      final content = await _moderationService.getContentById(report.reportedContentId, report.contentType);
      _contentCache[report.id] = content;
      return content;
    } catch (e) {
      debugPrint('Error getting reported content: $e');
      _contentCache[report.id] = null;
      return null;
    }
  }

  void _navigateToContentDetail(ContentReport report, Map<String, dynamic> content) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ContentDetailViewScreen(
          report: report,
          content: content,
        ),
      ),
    );
  }

  // NEW: Auto-escalate overdue reports
  Future<void> _autoEscalateOverdueReports() async {
    try {
      // Show loading state
      if (mounted) {
        setState(() {
          _isLoadingStats = true;
        });
      }
      
      await _moderationService.autoEscalateOverdueReports();
      
      // Refresh compliance stats
      if (mounted) {
        setState(() {
          _isLoadingStats = false;
        });
      }
      
      SafeContext.of(context).showSnackBar(
        const SnackBar(
          content: Text('Overdue reports have been escalated to all moderators'),
          backgroundColor: Colors.orange,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingStats = false;
        });
      }
      
      SafeContext.of(context).showSnackBar(
        SnackBar(
          content: Text('Error escalating reports: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

class _ReviewReportDialog extends StatefulWidget {
  final ContentReport report;

  const _ReviewReportDialog({required this.report});

  @override
  State<_ReviewReportDialog> createState() => _ReviewReportDialogState();
}

class _ReviewReportDialogState extends State<_ReviewReportDialog> {
  final _notesController = TextEditingController();
  ModerationAction _selectedAction = ModerationAction.warn;
  bool _isSubmitting = false;
  DateTime? _suspensionEndDate;
  int _suspensionDurationDays = 7; // Default 1 week

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submitReview() async {
    if (!mounted) return;
    
    setState(() => _isSubmitting = true);

    try {
      final moderatorId = context.read<AuthProviderAuth>().user?.uid ?? '';
      
      await ContentModerationService().reviewContentReport(
        reportId: widget.report.id,
        status: ModerationStatus.reviewed,
        moderatorId: moderatorId,
        moderatorNotes: _notesController.text.trim(),
        action: _selectedAction,
        suspensionEndDate: _suspensionEndDate,
      );

      if (mounted) {
        SafeContext.of(context).pop();
        SafeContext.of(context).showSnackBar(
          const SnackBar(
            content: Text('Report reviewed successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        SafeContext.of(context).showSnackBar(
          SnackBar(
            content: Text('Error reviewing report: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      title: Row(
        children: [
          Icon(
            Icons.edit,
            color: theme.colorScheme.primary,
            size: 20,
          ),
          const SizedBox(width: 8),
          const Text('Review Report'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              children: [
                Icon(
                  _getContentTypeIcon(widget.report.contentType),
                  size: 16,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  'Review report for: ${_getContentTypeDisplayName(widget.report.contentType)}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          
          const Text(
            'Action to take:',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          ...ModerationAction.values.map((action) => RadioListTile<ModerationAction>(
            title: Text(_getActionDisplayName(action)),
            subtitle: Text(_getActionDescription(action)),
            value: action,
            groupValue: _selectedAction,
            onChanged: (value) {
              setState(() {
                _selectedAction = value!;
                if (value == ModerationAction.suspend) {
                  _suspensionEndDate = DateTime.now().add(Duration(days: _suspensionDurationDays));
                } else {
                  _suspensionEndDate = null;
                }
              });
            },
            contentPadding: EdgeInsets.zero,
          )),
          
          // Suspension duration selector
          if (_selectedAction == ModerationAction.suspend) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Suspension Duration:',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          value: _suspensionDurationDays,
                          decoration: const InputDecoration(
                            labelText: 'Duration',
                            border: OutlineInputBorder(),
                          ),
                          items: [
                            DropdownMenuItem(value: 1, child: Text('1 Day')),
                            DropdownMenuItem(value: 3, child: Text('3 Days')),
                            DropdownMenuItem(value: 7, child: Text('1 Week')),
                            DropdownMenuItem(value: 14, child: Text('2 Weeks')),
                            DropdownMenuItem(value: 30, child: Text('1 Month')),
                            DropdownMenuItem(value: 90, child: Text('3 Months')),
                          ],
                          onChanged: (value) {
                            setState(() {
                              _suspensionDurationDays = value ?? 7;
                              _suspensionEndDate = DateTime.now().add(Duration(days: _suspensionDurationDays));
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.orange.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Suspension End Date:',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.orange.shade700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _suspensionEndDate != null 
                                    ? '${_suspensionEndDate!.day}/${_suspensionEndDate!.month}/${_suspensionEndDate!.year}'
                                    : 'Not set',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.orange.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          
          const SizedBox(height: 16),
          
          TextField(
            controller: _notesController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Moderator notes (optional)',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: theme.colorScheme.primary),
              ),
            ),
          ),
        ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => SafeContext.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isSubmitting ? null : _submitReview,
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.colorScheme.primary,
            foregroundColor: theme.colorScheme.onPrimary,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          ),
          child: _isSubmitting
              ? const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Submit Review'),
        ),
      ],
    );
  }

  String _getActionDisplayName(ModerationAction action) {
    switch (action) {
      case ModerationAction.warn:
        return 'Warn User';
      case ModerationAction.suspend:
        return 'Suspend User';
      case ModerationAction.ban:
        return 'Ban User';
      case ModerationAction.remove_content:
        return 'Remove Content';
    }
  }

  String _getActionDescription(ModerationAction action) {
    switch (action) {
      case ModerationAction.warn:
        return 'Send a warning message to the user';
      case ModerationAction.suspend:
        return 'Temporarily suspend the user account (select duration)';
      case ModerationAction.ban:
        return 'Permanently ban the user from the platform';
      case ModerationAction.remove_content:
        return 'Remove the reported content immediately';
    }
  }

  String _getContentTypeDisplayName(ContentType type) {
    switch (type) {
      case ContentType.message:
        return 'Message';
      case ContentType.broadcast:
        return 'Broadcast';
      case ContentType.event:
        return 'Event';
      case ContentType.profile:
        return 'Profile';
      case ContentType.comment:
        return 'Comment';
    }
  }

  IconData _getContentTypeIcon(ContentType type) {
    switch (type) {
      case ContentType.message:
        return Icons.message;
      case ContentType.broadcast:
        return Icons.broadcast_on_personal;
      case ContentType.event:
        return Icons.event;
      case ContentType.profile:
        return Icons.person;
      case ContentType.comment:
        return Icons.comment;
    }
  }
} 