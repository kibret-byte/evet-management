import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import '../providers/SimpleSubscriptionProvider.dart';
import '../providers/auth_provider.dart';
import '../providers/access_control_provider.dart';
import '../models/user_role.dart';
import '../screens/simple_subscription_screen.dart';
import '../utils/premium_access_checker.dart';
import '../widgets/common/subscription_dialog.dart';

/// Widget that checks premium access and shows appropriate content
class PremiumFeatureWidget extends StatefulWidget {
  final String feature;
  final Widget child;
  final Widget? fallbackWidget;
  final String? customMessage;
  final bool showSubscriptionInfo;

  const PremiumFeatureWidget({
    Key? key,
    required this.feature,
    required this.child,
    this.fallbackWidget,
    this.customMessage,
    this.showSubscriptionInfo = true,
  }) : super(key: key);

  @override
  State<PremiumFeatureWidget> createState() => _PremiumFeatureWidgetState();
}

class _PremiumFeatureWidgetState extends State<PremiumFeatureWidget> {
  bool _isInitialized = false;
  bool _isInitializing = false;
  String? _lastInitializedUserId;
  bool _hasAccess = false;
  bool _isLoading = true;
  DateTime? _loadingStartTime;
  static const Duration _minimumLoadingTime = Duration(milliseconds: 800);

  // Define your app's primary color here
  static const Color primaryColor = Color(0xFF545A92);

  @override
  void initState() {
    super.initState();
    _loadingStartTime = DateTime.now();
    // Start initialization immediately
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeAccessControl();
    });
  }

  @override
  void didUpdateWidget(covariant PremiumFeatureWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.feature != widget.feature) {
      _initializeAccessControl();
    }
  }

  void _initializeAccessControl() {
    final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
    final userId = authProvider.user?.uid;

    if (userId != null && userId != _lastInitializedUserId) {
      _performInitialization(userId);
    } else if (userId == null) {
      // No user logged in, show fallback
      setState(() {
        _isLoading = false;
        _hasAccess = false;
      });
    }
  }

  /// Performance monitoring - track loading times
  void _logPerformance(String operation, DateTime startTime) {
    final duration = DateTime.now().difference(startTime);
    debugPrint('⏱️ $operation took: ${duration.inMilliseconds}ms');
  }

  Future<void> _performInitialization(String userId) async {
    if (_isInitializing) return;

    final startTime = DateTime.now();
    setState(() {
      _isInitializing = true;
      _isLoading = true;
      _loadingStartTime = DateTime.now();
    });

    try {
      final subscriptionProvider = Provider.of<SimpleSubscriptionProvider>(context, listen: false);
      final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
      final userRole = authProvider.userRole;
      final userRoleStr = userRole?.value ?? 'client';

      // Check if user is admin - admins have access to all features
      if (userRole == UserRole.admin) {
        // Admin has access to all features, skip subscription checks
        _updateAccessState(subscriptionProvider);
        _logPerformance('Admin access granted', startTime);
      } else {
        // Initialize SimpleSubscriptionProvider if not already initialized for non-admin users
        if (!subscriptionProvider.hasActiveSubscription && subscriptionProvider.error == null) {
          await subscriptionProvider.initialize(userId, userRoleStr);
        }

        // Check access based on subscription status
        _updateAccessState(subscriptionProvider);
        _logPerformance('Simple initialization', startTime);
      }

      _lastInitializedUserId = userId;
      _isInitialized = true;
    } catch (e) {
      debugPrint('Error initializing subscription provider: $e');
      setState(() {
        _hasAccess = false;
        _isLoading = false;
      });
    } finally {
      if (mounted) {
        // Ensure minimum loading time for better UX
        final elapsed = DateTime.now().difference(_loadingStartTime!);
        if (elapsed < _minimumLoadingTime) {
          await Future.delayed(_minimumLoadingTime - elapsed);
        }
        setState(() {
          _isInitializing = false;
          _isLoading = false;
        });
      }
    }
  }

  void _updateAccessState(SimpleSubscriptionProvider subscriptionProvider) {
    if (mounted) {
      final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
      final userRole = authProvider.userRole;
      
      // Check if user is admin - admins have access to all features
      if (userRole == UserRole.admin) {
        setState(() {
          _hasAccess = true; // Admin has access to all features
        });
      } else {
        setState(() {
          _hasAccess = subscriptionProvider.hasActiveSubscription;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AccessControlProvider>(
      builder: (context, accessControl, child) {
        // Check if user is admin first - admins have access to all features
        final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
        final userRole = authProvider.userRole;
        
        if (userRole == UserRole.admin) {
          // Admin has access to all features
          return widget.child;
        }
        
        // For non-admin users, check subscription access
        final hasAccess = accessControl.hasFeatureAccess(widget.feature);
        
        if (hasAccess) {
          return widget.child;
        } else {
          return _buildPremiumPrompt();
        }
      },
    );
  }

  Widget _buildLoadingState() {
    return Container(
      color: Theme.of(context).colorScheme.background,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
                strokeWidth: 3,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Checking subscription status...',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: primaryColor,
                fontWeight: FontWeight.w500,
                fontSize: 16,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  String _getFeatureDescription(String feature) {
    switch (feature) {
      case 'create_event':
        return 'Create unlimited events';
      case 'send_message':
        return 'Send unlimited messages';
      case 'contact_artist':
        return 'Contact unlimited artists';
      case 'advanced_analytics':
        return 'Access to advanced analytics';
      case 'priority_support':
        return 'Priority customer support';
      default:
        return 'Access to premium features';
    }
  }

  String _getFeatureDisplayName(String feature) {
    switch (feature) {
      case 'create_event':
        return 'Event Creation';
      case 'send_message':
        return 'Messaging';
      case 'contact_artist':
        return 'Artist Contact';
      case 'advanced_analytics':
        return 'Advanced Analytics';
      case 'priority_support':
        return 'Priority Support';
      default:
        return 'Premium Feature';
    }
  }

  Widget _buildSubscriptionRequiredCard(
      BuildContext context,
      String feature,
      String? customMessage,
      ) {
    final benefits = [
      _getFeatureDescription(feature),
      'Priority support',
      'Access to all premium features',
    ];

    return Container(
      margin: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withOpacity(0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420, minWidth: 0),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Premium icon with enhanced gradient background
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          primaryColor.withOpacity(0.15),
                          primaryColor.withOpacity(0.08),
                          primaryColor.withOpacity(0.03),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: primaryColor.withOpacity(0.12),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(24),
                    child: Icon(
                      Icons.workspace_premium,
                      color: primaryColor,
                      size: 56,
                    ),
                  ),
                  const SizedBox(height: 28),
                  
                  // Feature title with enhanced typography
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: primaryColor.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Premium Feature',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // Feature name
                  Text(
                    _getFeatureDisplayName(feature),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.grey[800],
                      fontWeight: FontWeight.w600,
                      fontSize: 20,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  
                  // Description
                  Text(
                    customMessage ?? _getFeatureDescription(feature),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w500,
                      fontSize: 16,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 28),
                  
                  // Enhanced benefits list
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          primaryColor.withOpacity(0.06),
                          primaryColor.withOpacity(0.03),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: primaryColor.withOpacity(0.1),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Premium Benefits:',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...benefits.map((benefit) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.green.withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.check_circle,
                                  color: Colors.green[600],
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  benefit,
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.grey[700],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )).toList(),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  
                  // Action buttons with enhanced styling
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            // Refresh subscription status
                            final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
                            final userId = authProvider.user?.uid ?? '';
                            final userRole = authProvider.userRole?.value ?? 'client';

                            Provider.of<SimpleSubscriptionProvider>(context, listen: false)
                                .initialize(userId, userRole);
                          },
                          icon: const Icon(Icons.refresh, size: 18),
                          label: const Text('Refresh Status'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            side: BorderSide(color: Colors.grey.withOpacity(0.3)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  // Primary action button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
                        final userId = authProvider.user?.uid ?? '';
                        final userRole = authProvider.userRole?.value ?? 'client';

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => SimpleSubscriptionScreen(
                              userId: userId,
                              userRole: userRole,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.star, size: 20),
                      label: const Text(
                        'Upgrade to Premium',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                        shadowColor: primaryColor.withOpacity(0.3),
                      ),
                    ),
                  ),
                  
                  // Additional info
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.blue.withOpacity(0.1),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: Colors.blue[600],
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Unlock this feature and many more with a premium subscription',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.blue[700],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPremiumPrompt() {
    final benefits = [
      _getFeatureDescription(widget.feature),
      'Priority support',
      'Access to all premium features',
    ];
    return _buildSubscriptionRequiredCard(
      context,
      widget.feature,
      widget.customMessage,
    );
  }
}

/// Widget that shows premium content with access check
class PremiumContentWidget extends StatelessWidget {
  final String title;
  final String content;
  final String featureId;

  const PremiumContentWidget({
    Key? key,
    required this.title,
    required this.content,
    required this.featureId,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<SimpleSubscriptionProvider>(
      builder: (context, provider, child) {
        final hasAccess = provider.hasActiveSubscription;

        if (!hasAccess) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Icon(Icons.lock, size: 48, color: Colors.grey),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'This content requires premium access',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => _showUpgradeDialog(context),
                    child: const Text('Upgrade to Premium'),
                  ),
                ],
              ),
            ),
          );
        }

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.star, color: Colors.amber, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(content),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showUpgradeDialog(BuildContext context) {
    SubscriptionDialog.show(
      context,
      title: 'Premium Content',
      message: 'This content is only available to premium subscribers.',
      featureName: featureId,
    );
  }
}

/// Button that checks premium access before executing action
class PremiumActionButton extends StatelessWidget {
  final String label;
  final String featureId;
  final VoidCallback onPremiumAction;
  final String? title;
  final String? message;

  const PremiumActionButton({
    Key? key,
    required this.label,
    required this.featureId,
    required this.onPremiumAction,
    this.title,
    this.message,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: () => _handleAction(context),
      child: Text(label),
    );
  }

  Future<void> _handleAction(BuildContext context) async {
    final hasAccess = await PremiumAccessChecker.hasPremiumFeature(
      context,
      featureId,
    );

    if (hasAccess) {
      onPremiumAction();
    } else {
      SubscriptionDialog.show(
        context,
        title: title ?? 'Premium Feature',
        message: message ?? 'This action requires premium access.',
        featureName: featureId,
      );
    }
  }
}

/// Stream-based premium status indicator
class PremiumStatusIndicator extends StatelessWidget {
  const PremiumStatusIndicator({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<SimpleSubscriptionProvider>(
      builder: (context, provider, child) {
        final isPremium = provider.hasActiveSubscription;

        return Icon(
          isPremium ? Icons.star : Icons.star_border,
          color: isPremium ? Colors.amber : Colors.grey,
          size: 20,
        );
      },
    );
  }
}

/// Example usage in a screen
class PremiumFeatureExampleScreen extends StatelessWidget {
  const PremiumFeatureExampleScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Premium Features Example'),
        actions: const [
          PremiumStatusIndicator(),
          SizedBox(width: 16),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Example 1: Premium content widget
            PremiumContentWidget(
              title: 'Advanced Analytics',
              content: 'Detailed insights and reports about your events...',
              featureId: 'analytics',
            ),
            const SizedBox(height: 16),

            // Example 2: Premium feature widget with overlay
            PremiumFeatureWidget(
              feature: 'unlimited_events',
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Icon(Icons.event, size: 48),
                      const SizedBox(height: 8),
                      const Text(
                        'Create Unlimited Events',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      const Text('Create as many events as you want'),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Example 3: Premium action button
            PremiumActionButton(
              label: 'Export Data',
              featureId: 'export',
              title: 'Export Feature',
              message: 'Export your data to CSV/PDF format',
              onPremiumAction: () {
                // Handle export action
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Exporting data...')),
                );
              },
            ),
            const SizedBox(height: 16),

            // Example 4: Direct premium access check
            ElevatedButton(
              onPressed: () => _checkAccessDirectly(context),
              child: const Text('Check Premium Access'),
            ),
            const SizedBox(height: 16),

            // Example 5: Subscription status check
            ElevatedButton(
              onPressed: () => _checkSubscriptionStatus(context),
              child: const Text('Check Subscription Status'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _checkAccessDirectly(BuildContext context) async {
    final hasAccess = await context.hasPremiumAccess();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          hasAccess ? 'You have premium access!' : 'Premium access required',
        ),
        backgroundColor: hasAccess ? Colors.green : Colors.orange,
      ),
    );
  }

  Future<void> _checkSubscriptionStatus(BuildContext context) async {
    final provider = Provider.of<SimpleSubscriptionProvider>(context, listen: false);
    final subscriptionInfo = provider.subscriptionInfo;

    String message = '';
    if (provider.hasActiveSubscription) {
      message = 'Active subscription: ${subscriptionInfo?['type'] ?? 'Unknown'}';
    } else {
      message = 'No active subscription';
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
