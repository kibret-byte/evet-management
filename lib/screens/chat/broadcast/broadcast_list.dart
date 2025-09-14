import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../models/broadcast_summary.dart';
import '../../../providers/chat_provider.dart';
import '../../../services/broadcast_Service.dart';
import '../../../utils/safe_context.dart';
import '../../../config/theme.dart';
import '../../../widgets/common/app_drawer.dart';
import '../../../models/user_role.dart';
import 'broadcast_detail_page.dart';

class BroadcastListScreen extends StatefulWidget {
  const BroadcastListScreen({super.key});

  @override
  State<BroadcastListScreen> createState() => _BroadcastListScreenState();
}

class _BroadcastListScreenState extends State<BroadcastListScreen> {
  List<BroadcastSummary> broadcasts = [];
  bool isLoading = true;
  String? error;
  bool isRetrying = false;

  @override
  void initState() {
    super.initState();
    _loadBroadcasts();
  }

  Future<void> _loadBroadcasts() async {
    if (isRetrying) return;
    
    setState(() {
      isLoading = true;
      error = null;
      isRetrying = true;
    });

    try {
      final broadcastService = BroadcastService();
      final userId = context.read<AuthProviderAuth>().user?.uid;
      
      if (userId == null) {
        setState(() {
          error = 'User not authenticated';
          isLoading = false;
          isRetrying = false;
        });
        return;
      }

      final loadedBroadcasts = await broadcastService.fetchBroadcastsForUser(userId);
      
      if (mounted) {
        setState(() {
          broadcasts = loadedBroadcasts;
          isLoading = false;
          isRetrying = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = _getUserFriendlyErrorMessage(e.toString());
          isLoading = false;
          isRetrying = false;
        });
      }
    }
  }

  String _getUserFriendlyErrorMessage(String error) {
    if (error.contains('FAILED_PRECONDITION') || error.contains('requires an index')) {
      return 'Database configuration is being updated. Please try again in a moment.';
    } else if (error.contains('PERMISSION_DENIED')) {
      return 'You don\'t have permission to access broadcasts.';
    } else if (error.contains('UNAVAILABLE')) {
      return 'Service temporarily unavailable. Please check your connection and try again.';
    } else {
      return 'Unable to load broadcasts. Please try again.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.read<AuthProviderAuth>();
    final userRole = authProvider.userRole;
    
    // Check if user is admin
    if (userRole != UserRole.admin) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Broadcasts'),
          backgroundColor: AppTheme.primaryColor,
          foregroundColor: Colors.white,
          leading: Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.menu),
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          ),
        ),
        drawer: const AppDrawer(),
        body: _buildAccessDeniedBody(),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Broadcasts'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: isLoading ? null : _loadBroadcasts,
            tooltip: 'Refresh',
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: _buildBody(),
    );
  }

  Widget _buildAccessDeniedBody() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppTheme.primaryColor.withOpacity(0.1),
            Colors.white,
          ],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.accentColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(50),
                ),
                child: Icon(
                  Icons.admin_panel_settings,
                  size: 64,
                  color: AppTheme.accentColor,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Admin Only Feature',
                style: AppTheme.titleStyle.copyWith(
                  color: AppTheme.primaryColor,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Broadcast functionality is only available to administrators.',
                textAlign: TextAlign.center,
                style: AppTheme.bodyStyle.copyWith(
                  color: AppTheme.secondaryTextColor,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back),
                label: const Text('Go Back'),
                style: AppTheme.primaryButtonStyle,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
            ),
            SizedBox(height: 16),
            Text(
              'Loading broadcasts...',
              style: AppTheme.bodyStyle,
            ),
          ],
        ),
      );
    }

    if (error != null) {
      return _buildErrorState();
    }

    if (broadcasts.isEmpty) {
      return _buildEmptyState();
    }

    return _buildBroadcastList();
  }

  Widget _buildErrorState() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppTheme.accentColor.withOpacity(0.1),
            Colors.white,
          ],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.accentColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(50),
                ),
                child: Icon(
                  Icons.error_outline,
                  size: 64,
                  color: AppTheme.accentColor,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Unable to Load Broadcasts',
                style: AppTheme.titleStyle.copyWith(
                  color: AppTheme.primaryColor,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                error!,
                textAlign: TextAlign.center,
                style: AppTheme.bodyStyle.copyWith(
                  color: AppTheme.secondaryTextColor,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: isRetrying ? null : _loadBroadcasts,
                icon: isRetrying 
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
                label: Text(isRetrying ? 'Retrying...' : 'Retry'),
                style: AppTheme.primaryButtonStyle,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppTheme.primaryColor.withOpacity(0.1),
            Colors.white,
          ],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(50),
                ),
                child: Icon(
                  Icons.campaign_outlined,
                  size: 64,
                  color: AppTheme.primaryColor,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'No Broadcasts Available',
                style: AppTheme.titleStyle.copyWith(
                  color: AppTheme.primaryColor,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Broadcasts will appear here when they are created.',
                textAlign: TextAlign.center,
                style: AppTheme.bodyStyle.copyWith(
                  color: AppTheme.secondaryTextColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBroadcastList() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppTheme.primaryColor.withOpacity(0.05),
            Colors.white,
          ],
        ),
      ),
      child: ListView.builder(
        padding: const EdgeInsets.all(16.0),
        itemCount: broadcasts.length,
        itemBuilder: (context, index) {
          final broadcast = broadcasts[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 12.0),
            decoration: AppTheme.cardDecoration,
            child: ListTile(
              contentPadding: const EdgeInsets.all(16.0),
              leading: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.campaign,
                  color: AppTheme.primaryColor,
                  size: 24,
                ),
              ),
              title: Text(
                'Broadcast ${broadcast.id.substring(0, 8)}...',
                style: AppTheme.subtitleStyle.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    '${broadcast.recipientIds.length} recipients',
                    style: AppTheme.bodyStyle.copyWith(
                      color: AppTheme.secondaryTextColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatDate(broadcast.createdAt),
                    style: AppTheme.bodyStyle.copyWith(
                      color: AppTheme.secondaryTextColor,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              trailing: Icon(
                Icons.arrow_forward_ios,
                color: AppTheme.secondaryTextColor,
                size: 16,
              ),
              onTap: () {
                SafeContext.safeNavigate(
                  context,
                  BroadcastDetailPage(
                    broadcast: broadcast,
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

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
}
