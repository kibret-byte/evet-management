import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/user_role.dart';
import '../../screens/simple_subscription_screen.dart';

/// Professional subscription dialog with consistent styling
class SubscriptionDialog extends StatelessWidget {
  final String title;
  final String message;
  final String? featureName;
  final List<String>? benefits;
  final VoidCallback? onSubscribe;
  final VoidCallback? onCancel;

  // Define your app's primary color here
  static const Color primaryColor = Color(0xFF545A92);

  const SubscriptionDialog({
    Key? key,
    this.title = 'Premium Feature',
    this.message = 'This feature requires a premium subscription.',
    this.featureName,
    this.benefits,
    this.onSubscribe,
    this.onCancel,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 300),
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Transform.scale(
          scale: 0.8 + (0.2 * value),
          child: Opacity(
            opacity: value,
            child: Dialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              backgroundColor: Colors.white,
              elevation: 12,
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.9,
                  maxHeight: MediaQuery.of(context).size.height * 0.8,
                  minWidth: 280,
                ),
                padding: const EdgeInsets.all(24),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Premium icon with gradient background
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              primaryColor.withOpacity(0.1),
                              primaryColor.withOpacity(0.05),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                        ),
                        padding: const EdgeInsets.all(20),
                        child: Icon(
                          Icons.workspace_premium,
                          color: primaryColor,
                          size: 48,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Title
                      Text(
                        title,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),

                      // Message
                      Text(
                        message,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                          fontSize: 15,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),

                      // Feature-specific benefits
                      if (featureName != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: primaryColor.withOpacity(0.04),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: primaryColor.withOpacity(0.1),
                              width: 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.star,
                                    color: primaryColor,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Premium Benefits',
                                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              _buildBenefitsList(context),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Action buttons
                      LayoutBuilder(
                        builder: (context, constraints) {
                          if (constraints.maxWidth < 320) {
                            return Column(
                              children: [
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton(
                                    onPressed: () {
                                      Navigator.of(context).pop();
                                      onCancel?.call();
                                    },
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.grey[600],
                                      side: BorderSide(color: Colors.grey.withOpacity(0.3)),
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: const Text(
                                      'Maybe Later',
                                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: () {
                                      Navigator.of(context).pop();
                                      if (onSubscribe != null) {
                                        onSubscribe!();
                                      } else {
                                        _navigateToSubscription(context);
                                      }
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: primaryColor,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      elevation: 2,
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.star, size: 18),
                                        const SizedBox(width: 8),
                                        const Text(
                                          'Upgrade Now',
                                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(minWidth: 120),
                                  child: OutlinedButton(
                                    onPressed: () {
                                      Navigator.of(context).pop();
                                      onCancel?.call();
                                    },
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.grey[600],
                                      side: BorderSide(color: Colors.grey.withOpacity(0.3)),
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: const Text(
                                      'Maybe Later',
                                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(minWidth: 120),
                                  child: ElevatedButton(
                                    onPressed: () {
                                      Navigator.of(context).pop();
                                      if (onSubscribe != null) {
                                        onSubscribe!();
                                      } else {
                                        _navigateToSubscription(context);
                                      }
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: primaryColor,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      elevation: 2,
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.star, size: 18),
                                        const SizedBox(width: 8),
                                        const Text(
                                          'Upgrade Now',
                                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBenefitsList(BuildContext context) {
    final defaultBenefits = [
      'Unlimited Events & Broadcasts',
      'Advanced Analytics & Insights',
      'Priority Customer Support',
      'Unlimited Media Storage',
      'Enhanced Security & Privacy',
      'Real-time Sync & Notifications',
      'Premium Chat Features',
      'Advanced Event Management',
    ];

    final benefitsList = benefits ?? defaultBenefits;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: benefitsList.map((benefit) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 2),
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(
                color: Colors.green,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check,
                color: Colors.white,
                size: 8,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                benefit,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[600],
                ),
              ),
            ),
          ],
        ),
      )).toList(),
    );
  }

  void _navigateToSubscription(BuildContext context) {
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
  }

  /// Show subscription dialog with consistent styling
  static Future<void> show(
      BuildContext context, {
        String title = 'Premium Feature',
        String message = 'This feature requires a premium subscription.',
        String? featureName,
        List<String>? benefits,
        VoidCallback? onSubscribe,
        VoidCallback? onCancel,
      }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => SubscriptionDialog(
        title: title,
        message: message,
        featureName: featureName,
        benefits: benefits,
        onSubscribe: onSubscribe,
        onCancel: onCancel,
      ),
    );
  }

  /// Show subscription dialog for chat feature
  static Future<void> showForChat(
      BuildContext context, {
        VoidCallback? onSubscribe,
        VoidCallback? onCancel,
      }) {
    return show(
      context,
      title: 'Chat Feature Locked',
      message: 'You need a subscription to access the chat feature. Subscribe now to connect with other users!',
      featureName: 'Chat',
      benefits: [
        'Unlimited Chat Conversations',
        'Group Chat & Broadcasts',
        'File & Media Sharing',
        'Real-time Notifications',
        'Chat History & Search',
        'Priority Support',
      ],
      onSubscribe: onSubscribe,
      onCancel: onCancel,
    );
  }

  /// Show subscription dialog for event creation
  static Future<void> showForEventCreation(
      BuildContext context, {
        VoidCallback? onSubscribe,
        VoidCallback? onCancel,
      }) {
    return show(
      context,
      title: 'Event Creation Locked',
      message: 'You need a subscription to create and manage events. Subscribe now to start organizing!',
      featureName: 'Event Creation',
      benefits: [
        'Unlimited Event Creation',
        'Advanced Event Management',
        'Analytics & Insights',
        'Custom Branding',
        'Priority Support',
        'Enhanced Security',
      ],
      onSubscribe: onSubscribe,
      onCancel: onCancel,
    );
  }

  /// Show subscription dialog for profile features
  static Future<void> showForProfile(
      BuildContext context, {
        VoidCallback? onSubscribe,
        VoidCallback? onCancel,
      }) {
    return show(
      context,
      title: 'Profile Features Locked',
      message: 'You need a subscription to access advanced profile features. Subscribe now to enhance your profile!',
      featureName: 'Profile Features',
      benefits: [
        'Enhanced Profile Customization',
        'Portfolio & Gallery',
        'Experience & Skills',
        'Verification Badge',
        'Priority Listing',
        'Advanced Analytics',
      ],
      onSubscribe: onSubscribe,
      onCancel: onCancel,
    );
  }

  /// Show subscription dialog for analytics
  static Future<void> showForAnalytics(
      BuildContext context, {
        VoidCallback? onSubscribe,
        VoidCallback? onCancel,
      }) {
    return show(
      context,
      title: 'Analytics Feature Locked',
      message: 'You need a subscription to access detailed analytics. Subscribe now to get insights!',
      featureName: 'Analytics',
      benefits: [
        'Detailed Event Analytics',
        'User Engagement Metrics',
        'Revenue Tracking',
        'Custom Reports',
        'Data Export',
        'Real-time Insights',
      ],
      onSubscribe: onSubscribe,
      onCancel: onCancel,
    );
  }

  /// Show subscription dialog for unlimited events
  static Future<void> showForUnlimitedEvents(
      BuildContext context, {
        VoidCallback? onSubscribe,
        VoidCallback? onCancel,
      }) {
    return show(
      context,
      title: 'Unlimited Events Locked',
      message: 'You need a subscription to create unlimited events. Subscribe now to expand your reach!',
      featureName: 'Unlimited Events',
      benefits: [
        'Create Unlimited Events',
        'Advanced Event Templates',
        'Custom Event Branding',
        'Enhanced Event Promotion',
        'Priority Event Listing',
        'Detailed Event Analytics',
      ],
      onSubscribe: onSubscribe,
      onCancel: onCancel,
    );
  }

  /// Show subscription dialog for export features
  static Future<void> showForExport(
      BuildContext context, {
        VoidCallback? onSubscribe,
        VoidCallback? onCancel,
      }) {
    return show(
      context,
      title: 'Export Feature Locked',
      message: 'You need a subscription to export your data. Subscribe now to access export features!',
      featureName: 'Export',
      benefits: [
        'Export to CSV/PDF/Excel',
        'Custom Export Templates',
        'Scheduled Exports',
        'Bulk Data Export',
        'Advanced Filtering',
        'Cloud Storage Integration',
      ],
      onSubscribe: onSubscribe,
      onCancel: onCancel,
    );
  }
}
