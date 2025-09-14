import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/SimpleSubscriptionProvider.dart';

class SimpleSubscriptionScreen extends StatefulWidget {
  final String userId;
  final String userRole;

  const SimpleSubscriptionScreen({
    Key? key,
    required this.userId,
    required this.userRole,
  }) : super(key: key);

  @override
  State<SimpleSubscriptionScreen> createState() => _SimpleSubscriptionScreenState();
}

class _SimpleSubscriptionScreenState extends State<SimpleSubscriptionScreen> {
  // Define your app's primary color here
  static const Color primaryColor = Color(0xFF545A92);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SimpleSubscriptionProvider>().initialize(
        widget.userId,
        widget.userRole,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Premium Subscription'),
        elevation: 0,
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Consumer<SimpleSubscriptionProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Loading subscription options...'),
                ],
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header Section
                _buildHeader(),
                const SizedBox(height: 24),

                // Subscription Status
                _buildSubscriptionStatus(provider),
                const SizedBox(height: 24),

                // Available Packages
                if (!provider.hasActiveSubscription) ...[
                  _buildAvailablePackages(provider),
                  const SizedBox(height: 24),
                ],

                // Features Section
                _buildFeaturesSection(),
                const SizedBox(height: 24),

                // Restore Button
                _buildRestoreButton(provider),

                // Error Message
                if (provider.error != null) ...[
                  const SizedBox(height: 20),
                  _buildErrorMessage(provider),
                ],

                const SizedBox(height: 24),
                _buildTermsAndPrivacy(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader() {
    final isServiceProvider = widget.userRole != 'client';
    final roleTitle = isServiceProvider ? 'Service Provider Premium' : 'Client Premium';
    final roleDescription = isServiceProvider 
        ? 'Boost your business as a service provider (artist, event organizer, etc.)'
        : 'Enhance your experience as a client booking services';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          roleTitle,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: primaryColor,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          roleDescription,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildSubscriptionStatus(SimpleSubscriptionProvider provider) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: provider.hasActiveSubscription
              ? [primaryColor.withOpacity(0.1), primaryColor.withOpacity(0.05)]
              : [Colors.grey.withOpacity(0.1), Colors.grey.withOpacity(0.05)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: provider.hasActiveSubscription
              ? primaryColor.withOpacity(0.3)
              : Colors.grey.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: provider.hasActiveSubscription
                      ? Colors.green.withOpacity(0.1)
                      : Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  provider.hasActiveSubscription ? Icons.verified : Icons.info_outline,
                  color: provider.hasActiveSubscription ? Colors.green : Colors.red,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Subscription Status',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(
                provider.hasActiveSubscription ? Icons.check_circle : Icons.info_outline,
                color: provider.hasActiveSubscription ? Colors.green : Colors.orange,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                provider.hasActiveSubscription ? 'Active' : 'No Active Plan',
                style: TextStyle(
                  color: provider.hasActiveSubscription ? Colors.green : Colors.orange,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          if (!provider.hasActiveSubscription) ...[
            const SizedBox(height: 8),
            Text(
              'Choose a plan below to unlock premium features',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
          ],
          if (provider.subscriptionInfo != null) ...[
            const SizedBox(height: 12),
            _buildStatusRow('Type', provider.subscriptionInfo!['type']),
            _buildStatusRow('Product', provider.subscriptionInfo!['productId']),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.grey[600],
            ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvailablePackages(SimpleSubscriptionProvider provider) {
    if (provider.availablePackages.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.grey.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.shopping_cart_outlined,
              size: 48,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            Text(
              'No Plans Available',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'No packages available for your role.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Choose Your Plan',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        ...provider.availablePackages.map((package) => _buildPackageCard(package, provider)),
      ],
    );
  }

  Widget _buildPackageCard(package, SimpleSubscriptionProvider provider) {
    final isPopular = true; // You can add logic to determine popular plans

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isPopular ? primaryColor : Colors.grey.withOpacity(0.3),
          width: isPopular ? 2 : 1,
        ),
        boxShadow: isPopular ? [
          BoxShadow(
            color: primaryColor.withOpacity(0.2),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ] : null,
      ),
      child: Column(
        children: [
          if (isPopular)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: primaryColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(14),
                  topRight: Radius.circular(14),
                ),
              ),
              child: Text(
                'RECOMMENDED',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(
                  _getPackageTitle(package.storeProduct.identifier),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      package.storeProduct.priceString,
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '/ month',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: provider.isLoading
                        ? null
                        : () => _purchasePackage(package, provider),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isPopular ? primaryColor : Colors.white,
                      foregroundColor: isPopular ? Colors.white : primaryColor,
                      side: isPopular ? null : BorderSide(color: primaryColor),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: isPopular ? 4 : 0,
                    ),
                    child: provider.isLoading
                        ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : const Text(
                      'Subscribe',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturesSection() {
    final isServiceProvider = widget.userRole != 'client';
    final featuresDescription = isServiceProvider 
        ? 'Unlock powerful tools to boost your business as a service provider'
        : 'Unlock powerful tools to enhance your experience as a client';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.star,
              color: primaryColor,
              size: 24,
            ),
            const SizedBox(width: 8),
            Text(
              'Premium Features',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          featuresDescription,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(height: 16),
        if (isServiceProvider) ...[
          // Service Provider-specific features
          _buildFeatureItem(
            Icons.verified, 
            'Verified Service Provider Badge', 
            'Get a verified badge to stand out and build trust with clients'
          ),
          _buildFeatureItem(
            Icons.visibility, 
            'Enhanced Profile Visibility', 
            'Your profile appears higher in search results and gets more views'
          ),
          _buildFeatureItem(
            Icons.work, 
            'Unlimited Service Listings', 
            'List unlimited services and showcase your offerings'
          ),
          _buildFeatureItem(
            Icons.chat, 
            'Direct Client Communication', 
            'Chat directly with clients and negotiate your terms'
          ),
          _buildFeatureItem(
            Icons.analytics, 
            'Business Analytics', 
            'Track your booking success, profile views, and earnings'
          ),
          _buildFeatureItem(
            Icons.cloud_upload, 
            'Unlimited Portfolio Upload', 
            'Showcase unlimited photos, videos, and samples of your work'
          ),
          _buildFeatureItem(
            Icons.schedule, 
            'Advanced Availability Management', 
            'Set your availability and manage your calendar efficiently'
          ),
          _buildFeatureItem(
            Icons.notifications_active, 
            'Priority Booking Alerts', 
            'Get instant notifications for new booking opportunities'
          ),
          _buildFeatureItem(
            Icons.payment, 
            'Secure Payment Processing', 
            'Receive payments securely and track your earnings'
          ),
          _buildFeatureItem(
            Icons.support_agent, 
            'Priority Service Provider Support', 
            'Get dedicated support for service providers'
          ),
        ] else ...[
          // Client-specific features
          _buildFeatureItem(
            Icons.search, 
            'Advanced Service Discovery', 
            'Find and connect with verified service providers easily'
          ),
          _buildFeatureItem(
            Icons.favorite, 
            'Favorites & Wishlist', 
            'Save your favorite service providers for quick access'
          ),
          _buildFeatureItem(
            Icons.chat, 
            'Premium Chat & Messaging', 
            'Direct communication with service providers'
          ),
          _buildFeatureItem(
            Icons.rate_review, 
            'Unlimited Reviews & Ratings', 
            'Share your experiences and help other clients'
          ),
          _buildFeatureItem(
            Icons.notifications_active, 
            'Priority Notifications', 
            'Get instant updates on bookings, messages, and service changes'
          ),
          _buildFeatureItem(
            Icons.verified, 
            'Verified Client Badge', 
            'Stand out with a verified profile and build trust'
          ),
          _buildFeatureItem(
            Icons.search, 
            'Advanced Search & Filters', 
            'Find service providers with powerful search capabilities'
          ),
          _buildFeatureItem(
            Icons.cloud_upload, 
            'Unlimited Media Upload', 
            'Upload photos and videos for your service requests'
          ),
          _buildFeatureItem(
            Icons.support_agent, 
            'Priority Customer Support', 
            'Get faster response times from our support team'
          ),
        ],
      ],
    );
  }

  Widget _buildFeatureItem(IconData icon, String title, String description) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: primaryColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRestoreButton(SimpleSubscriptionProvider provider) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: provider.isLoading
            ? null
            : () => provider.restorePurchases(),
        icon: const Icon(Icons.restore),
        label: const Text('Restore Purchases'),
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryColor,
          side: BorderSide(color: primaryColor),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorMessage(SimpleSubscriptionProvider provider) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(Icons.error, color: Colors.red, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              provider.error!,
              style: const TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          TextButton(
            onPressed: provider.clearError,
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Dismiss'),
          ),
        ],
      ),
    );
  }

  Widget _buildTermsAndPrivacy() {
    return Column(
      children: [
        const Divider(),
        const SizedBox(height: 16),
        Text(
          'By subscribing, you agree to our Terms of Service and Privacy Policy.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton(
              onPressed: () {
                // Navigate to terms of service
              },
              child: const Text('Terms of Service'),
            ),
            Text(
              '•',
              style: TextStyle(color: Colors.grey[400]),
            ),
            TextButton(
              onPressed: () {
                // Navigate to privacy policy
              },
              child: const Text('Privacy Policy'),
            ),
          ],
        ),
      ],
    );
  }

  String _getPackageTitle(String productId) {
    if (productId.contains('client')) {
      return 'Client Premium';
    } else if (productId.contains('provider')) {
      return 'Service Provider Premium';
    }
    return 'Monthly Plan';
  }

  Future<void> _purchasePackage(package, SimpleSubscriptionProvider provider) async {
    final success = await provider.purchasePackage(package);

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Text('Purchase successful!'),
            ],
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      );
    }
  }
}
